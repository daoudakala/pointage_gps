import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, In } from 'typeorm';

import { Absence } from './entities/absence.entity';
import { StatutDemande } from './entities/demande.enums';
import { CreateAbsenceDto } from './dto/create-absence.dto';
import { TraiterAbsenceDto } from './dto/traiter-absence.dto';
import { NotificationsService } from './notifications.service';
import { TypeNotification } from './entities/notification.entity';
import { AuthService } from '../auth/auth.service';

@Injectable()
export class AbsencesService {
  constructor(
    @InjectRepository(Absence) private absenceRepository: Repository<Absence>,
    private notificationsService: NotificationsService,
    private authService: AuthService,
  ) {}

  async declarer(userId: string, dto: CreateAbsenceDto): Promise<Absence> {
    if (dto.dateFin < dto.dateDebut) {
      throw new BadRequestException('La date de fin doit être postérieure ou égale à la date de début');
    }
    const absence = this.absenceRepository.create({
      userId,
      type: dto.type,
      dateDebut: dto.dateDebut,
      dateFin: dto.dateFin,
      motif: dto.motif ?? null,
    });
    return this.absenceRepository.save(absence);
  }

  async traiter(id: string, validatorId: string, dto: TraiterAbsenceDto): Promise<Absence> {
    const absence = await this.absenceRepository.findOne({ where: { id } });
    if (!absence) throw new NotFoundException('Absence introuvable');

    absence.statut = dto.statut === 'validee' ? StatutDemande.VALIDEE : StatutDemande.REFUSEE;
    absence.traitePar = validatorId;
    absence.traiteLe = new Date();
    const enregistree = await this.absenceRepository.save(absence);

    await this.notificationsService.creerEtEnvoyer(
      absence.userId,
      TypeNotification.CHANGEMENT_STATUT_DEMANDE,
      'Mise à jour de votre déclaration d\'absence',
      `Votre absence du ${absence.dateDebut} au ${absence.dateFin} a été ${dto.statut === 'validee' ? 'validée' : 'refusée'}.`,
    );

    return enregistree;
  }

  async listerParUtilisateur(userId: string): Promise<Absence[]> {
    return this.absenceRepository.find({ where: { userId }, order: { createdAt: 'DESC' } });
  }


  
async enAttente(userIds?: string[]): Promise<(Absence & { nom: string })[]> {
    const absences = await this.absenceRepository.find({
      where: {
        statut: StatutDemande.EN_ATTENTE,
        ...(userIds ? { userId: In(userIds.length ? userIds : ['__aucun__']) } : {}),
      },
      order: { createdAt: 'ASC' },
    });
    const noms = await this.authService.getNomsParIds(absences.map((a) => a.userId));
    return absences.map((a) => ({ ...a, nom: noms[a.userId] ?? 'Utilisateur inconnu' }));
  }

  async traitees(statut?: StatutDemande, userIds?: string[]): Promise<(Absence & { nom: string })[]> {
    const statuts =
      statut && statut !== StatutDemande.EN_ATTENTE
        ? [statut]
        : [StatutDemande.VALIDEE, StatutDemande.REFUSEE];

    const absences = await this.absenceRepository.find({
      where: {
        statut: In(statuts),
        ...(userIds ? { userId: In(userIds.length ? userIds : ['__aucun__']) } : {}),
      },
      order: { traiteLe: 'DESC' },
    });
    const noms = await this.authService.getNomsParIds(absences.map((a) => a.userId));
    return absences.map((a) => ({ ...a, nom: noms[a.userId] ?? 'Utilisateur inconnu' }));
  }
}