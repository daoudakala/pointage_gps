import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, In } from 'typeorm';

import { DemandePermission } from './entities/demande-permission.entity';
import { StatutDemande } from './entities/demande.enums';
import { CreatePermissionDto } from './dto/create-permission.dto';
import { TraiterPermissionDto } from './dto/traiter-permission.dto';
import { NotificationsService } from './notifications.service';
import { TypeNotification } from './entities/notification.entity';
import { AuthService } from '../auth/auth.service';


@Injectable()
export class PermissionsService {
  constructor(
    @InjectRepository(DemandePermission) private permissionRepository: Repository<DemandePermission>,
    private notificationsService: NotificationsService,
    private authService: AuthService,
  ) {}

  async soumettre(userId: string, dto: CreatePermissionDto): Promise<DemandePermission> {
    if (dto.dateFin < dto.dateDebut) {
      throw new BadRequestException('La date de fin doit être postérieure ou égale à la date de début');
    }
    const demande = this.permissionRepository.create({
      userId,
      type: dto.type,
      dateDebut: dto.dateDebut,
      dateFin: dto.dateFin,
      motif: dto.motif,
      pieceJustificativeUrl: dto.pieceJustificativeUrl ?? null,
    });
    return this.permissionRepository.save(demande);
  }

  async traiter(id: string, validatorId: string, dto: TraiterPermissionDto): Promise<DemandePermission> {
    const demande = await this.permissionRepository.findOne({ where: { id } });
    if (!demande) throw new NotFoundException('Demande introuvable');

    demande.statut = dto.statut === 'validee' ? StatutDemande.VALIDEE : StatutDemande.REFUSEE;
    demande.commentaireResponsable = dto.commentaireResponsable ?? null;
    demande.traitePar = validatorId;
    demande.traiteLe = new Date();
    const enregistree = await this.permissionRepository.save(demande);

    await this.notificationsService.creerEtEnvoyer(
      demande.userId,
      TypeNotification.CHANGEMENT_STATUT_DEMANDE,
      'Mise à jour de votre demande de permission',
      `Votre demande du ${demande.dateDebut} au ${demande.dateFin} a été ${dto.statut === 'validee' ? 'validée' : 'refusée'}.`,
    );

    return enregistree;
  }

async enAttente(userIds?: string[]): Promise<(DemandePermission & { nom: string })[]> {
    const demandes = await this.permissionRepository.find({
      where: {
        statut: StatutDemande.EN_ATTENTE,
        ...(userIds ? { userId: In(userIds.length ? userIds : ['__aucun__']) } : {}),
      },
      order: { createdAt: 'ASC' },
    });
    const noms = await this.authService.getNomsParIds(demandes.map((d) => d.userId));
    return demandes.map((d) => ({ ...d, nom: noms[d.userId] ?? 'Utilisateur inconnu' }));
  }

  async listerParUtilisateur(userId: string): Promise<DemandePermission[]> {
    return this.permissionRepository.find({ where: { userId }, order: { createdAt: 'DESC' } });
  }

  async traitees(statut?: StatutDemande, userIds?: string[]): Promise<(DemandePermission & { nom: string })[]> {
    const statuts =
      statut && statut !== StatutDemande.EN_ATTENTE
        ? [statut]
        : [StatutDemande.VALIDEE, StatutDemande.REFUSEE];

    const demandes = await this.permissionRepository.find({
      where: {
        statut: In(statuts),
        ...(userIds ? { userId: In(userIds.length ? userIds : ['__aucun__']) } : {}),
      },
      order: { traiteLe: 'DESC' },
    });
    const noms = await this.authService.getNomsParIds(demandes.map((d) => d.userId));
    return demandes.map((d) => ({ ...d, nom: noms[d.userId] ?? 'Utilisateur inconnu' }));
  }
  
}