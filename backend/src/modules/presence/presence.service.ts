import { Injectable, NotFoundException, BadRequestException, ForbiddenException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, QueryFailedError } from 'typeorm';
import { randomUUID } from 'crypto';

import { Presence, ModeValidationPresence, StatutFraude } from './entities/presence.entity';
import { ZoneGeofence } from './entities/zone-geofence.entity';
import { CreatePresenceDto } from './dto/create-presence.dto';
import { ValiderPresenceDto } from './dto/valider-presence.dto';
import { CorrigerPresenceDto } from './dto/corriger-presence.dto';
import { CreateZoneDto, UpdateZoneDto } from './dto/zone.dto';
import { FraudDetectionService } from './fraud-detection.service';
import { AuthService } from '../auth/auth.service';
import { OrganisationService } from '../organisation/organisation.service';
import { ProgrammesService } from '../programmes/programmes.service';
import { RoleUtilisateur } from '../auth/entities/user.entity';
import type { AuthenticatedUser } from '../../common/decorators/current-user.decorator';

// Code d'erreur PostgreSQL pour une violation de contrainte UNIQUE
const PG_UNIQUE_VIOLATION = '23505';

@Injectable()
export class PresenceService {
  constructor(
    @InjectRepository(Presence) private presenceRepository: Repository<Presence>,
    @InjectRepository(ZoneGeofence) private zoneRepository: Repository<ZoneGeofence>,
    private fraudDetectionService: FraudDetectionService,
    private authService: AuthService,
    private organisationService: OrganisationService,
    private programmesService: ProgrammesService,

  ) {}

  async creerPointage(userId: string, dto: CreatePresenceDto): Promise<Presence> {
    const zone = await this.zoneRepository.findOne({ where: { id: dto.zoneId } });
    if (!zone || !zone.actif) {
      throw new NotFoundException('Zone de geofencing introuvable ou inactive');
    }

    const horodatage = new Date(dto.horodatageLocal);
    const dateDuJour = horodatage.toISOString().slice(0, 10);

    const pointageExistant = await this.presenceRepository.findOne({
      where: { userId, zoneId: dto.zoneId, date: dateDuJour },
    });
    if (pointageExistant) {
      return pointageExistant;
    }

    const dernierPointage = await this.presenceRepository.findOne({
      where: { userId },
      order: { createdAt: 'DESC' },
    });

    const analyse = this.fraudDetectionService.analyser(
      {
        latitude: dto.latitude,
        longitude: dto.longitude,
        positionSimulee: dto.positionSimulee,
        horodatage,
      },
      zone,
      dernierPointage,
    );

    const retardMinutes = await this.calculerRetard(userId, horodatage);
    const heureStr = horodatage.toISOString().slice(11, 16);
    const programmeId = await this.programmesService.trouverProgrammePourPointage(
      dto.zoneId,
      dateDuJour,
      heureStr,
    );

    const presence = this.presenceRepository.create({
      clientEventId: dto.clientEventId,
      userId,
      zoneId: dto.zoneId,
      programmeId,
      date: dateDuJour,
      heureArrivee: horodatage,
      latitude: dto.latitude,
      longitude: dto.longitude,
      precisionGpsMetres: dto.precisionGpsMetres ?? null,
      batteriePourcentage: dto.batteriePourcentage ?? null,
      versionApp: dto.versionApp ?? null,
      retardMinutes,
      modeValidation: ModeValidationPresence.AUTOMATIQUE,
      positionSimulee: dto.positionSimulee ?? false,
      statutFraude: analyse.suspect ? StatutFraude.SUSPECT : StatutFraude.NORMAL,
      motifTraitement: analyse.suspect ? analyse.motifs.join(' ; ') : null,
    });

    try {
      return await this.presenceRepository.save(presence);
    } catch (error) {
      // Idempotence : si ce client_event_id existe déjà (rejeu réseau depuis
      // la queue offline du mobile), on renvoie l'enregistrement existant
      // plutôt que de faire échouer la requête — voir Architecture_Frontend, section 4.
      if (this.estViolationUnicite(error)) {
        const existant = await this.presenceRepository.findOne({
          where: { clientEventId: dto.clientEventId },
        });
        if (existant) return existant;
      }
      throw error;
    }
  }

  async enregistrerConfirmationManuelle(userId: string, dto: CreatePresenceDto): Promise<Presence> {
    const presence = await this.creerPointage(userId, dto);
    presence.modeValidation = ModeValidationPresence.CONFIRMATION_MANUELLE;
    return this.presenceRepository.save(presence);
  }
  async saisieManuelle(
    targetUserId: string,
    programmeId: string,
    dateStr: string,
    heureStr: string,
    acteur: AuthenticatedUser,
  ): Promise<Presence> {
    if (acteur.role !== RoleUtilisateur.ADMIN) {
      const departementCible = await this.authService.getDepartementIdUtilisateur(targetUserId);
      if (!acteur.departementId || departementCible !== acteur.departementId) {
        throw new ForbiddenException(
          'Vous ne pouvez saisir une présence que pour les membres de votre département.',
        );
      }
    }

    const programme = await this.programmesService.trouver(programmeId);
    if (!programme || !programme.actif) {
      throw new NotFoundException('Programme introuvable ou inactif');
    }

    const zone = await this.zoneRepository.findOne({ where: { id: programme.zoneId } });
    if (!zone) throw new NotFoundException('Zone du programme introuvable');

    const horodatage = new Date(`${dateStr}T${heureStr}:00Z`);

    const pointageExistant = await this.presenceRepository.findOne({
      where: { userId: targetUserId, zoneId: programme.zoneId, date: dateStr },
    });
    if (pointageExistant) {
      return pointageExistant;
    }

    const retardMinutes = await this.calculerRetard(targetUserId, horodatage);

    const presence = this.presenceRepository.create({
      clientEventId: randomUUID(),
      userId: targetUserId,
      zoneId: programme.zoneId,
      programmeId: programme.id,
      date: dateStr,
      heureArrivee: horodatage,
      latitude: zone.latitude,
      longitude: zone.longitude,
      retardMinutes,
      modeValidation: ModeValidationPresence.SAISIE_RESPONSABLE,
      positionSimulee: false,
      statutFraude: StatutFraude.NORMAL,
      traitePar: acteur.userId,
      motifTraitement: 'Saisie manuelle par le responsable (serviteur sans smartphone)',
    });

    return this.presenceRepository.save(presence);
  }

  async historique(
    userId: string | undefined,
    dateDebut?: string,
    dateFin?: string,
  ): Promise<Presence[]> {
    const qb = this.presenceRepository.createQueryBuilder('presence');
    if (userId) qb.andWhere('presence.userId = :userId', { userId });
    if (dateDebut) qb.andWhere('presence.date >= :dateDebut', { dateDebut });
    if (dateFin) qb.andWhere('presence.date <= :dateFin', { dateFin });
    qb.orderBy('presence.heureArrivee', 'DESC');
    return qb.getMany();
  }

  async fileAVerifier(): Promise<Presence[]> {
    return this.presenceRepository.find({
      where: { statutFraude: StatutFraude.SUSPECT },
      order: { createdAt: 'ASC' },
    });
  }

  async traiterPointageSuspect(
    id: string,
    validatorId: string,
    dto: ValiderPresenceDto,
  ): Promise<Presence> {
    const presence = await this.presenceRepository.findOne({ where: { id } });
    if (!presence) throw new NotFoundException('Pointage introuvable');
    if (presence.statutFraude !== StatutFraude.SUSPECT) {
      throw new BadRequestException("Ce pointage n'est pas dans la file de vérification");
    }

    presence.statutFraude =
      dto.decision === 'valide_responsable' ? StatutFraude.VALIDE_RESPONSABLE : StatutFraude.REJETE;
    presence.traitePar = validatorId;
    presence.motifTraitement = dto.motif;

    return this.presenceRepository.save(presence);
  }

  async corrigerManuel(id: string, correcteurId: string, dto: CorrigerPresenceDto): Promise<Presence> {
    const presence = await this.presenceRepository.findOne({ where: { id } });
    if (!presence) throw new NotFoundException('Pointage introuvable');

    if (dto.heureArrivee) presence.heureArrivee = new Date(dto.heureArrivee);
    if (dto.heureDepart) presence.heureDepart = new Date(dto.heureDepart);

    presence.modeValidation = ModeValidationPresence.CORRECTION_RESPONSABLE;
    presence.traitePar = correcteurId;
    presence.motifTraitement = dto.motif;

    return this.presenceRepository.save(presence);
  }

  // --- Zones ---

  async listerZones(): Promise<ZoneGeofence[]> {
      return this.zoneRepository.find({ where: { actif: true }, order: { nom: 'ASC' } });
    }

  async creerZone(dto: CreateZoneDto): Promise<ZoneGeofence> {
    const zone = this.zoneRepository.create({
      nom: dto.nom,
      departementId: dto.departementId ?? null,
      latitude: dto.latitude,
      longitude: dto.longitude,
      rayonMetres: dto.rayonMetres ?? 100,
      tempsMinimumSecondes: dto.tempsMinimumSecondes ?? 60,
      precisionGpsMinimaleMetres: dto.precisionGpsMinimaleMetres ?? 50,
      horaireDebut: dto.horaireDebut ?? null,
      horaireFin: dto.horaireFin ?? null,
    });
    return this.zoneRepository.save(zone);
  }

  async modifierZone(id: string, dto: UpdateZoneDto): Promise<ZoneGeofence> {
    const zone = await this.zoneRepository.findOne({ where: { id } });
    if (!zone) throw new NotFoundException('Zone introuvable');
    Object.assign(zone, dto);
    return this.zoneRepository.save(zone);
  }

  // --- privé ---

  /**
   * Retourne le retard en minutes, ou 0 si le serviteur n'a pas encore
   * d'affectation (departementId nul) ou n'est pas en retard.
   *
   * Hypothèse assumée : on compare directement les heures UTC de
   * l'horodatage à l'heure prévue stockée en base, sans conversion de
   * fuseau horaire. Ça fonctionne correctement pour la Côte d'Ivoire
   * (UTC+0, cf. section 17 du cahier des charges) mais casserait pour un
   * déploiement dans un autre fuseau — à généraliser avec une vraie
   * conversion de fuseau horaire si l'app est un jour utilisée ailleurs.
   */
  private async calculerRetard(userId: string, horodatage: Date): Promise<number> {
    const departementId = await this.authService.getDepartementIdUtilisateur(userId);
    if (!departementId) return 0;

    const departement = await this.organisationService.obtenirDepartement(departementId);
    if (!departement) return 0;

    const [heurePrevue, minutePrevue] = departement.heureArriveePrevue.split(':').map(Number);
    const minutesPrevues = heurePrevue * 60 + minutePrevue;
    const minutesReelles = horodatage.getUTCHours() * 60 + horodatage.getUTCMinutes();

    const ecart = minutesReelles - minutesPrevues - departement.toleranceRetardMinutes;
    return Math.max(0, ecart);
  }

  private estViolationUnicite(error: unknown): boolean {
    return (
      error instanceof QueryFailedError &&
      (error as unknown as { code?: string }).code === PG_UNIQUE_VIOLATION
    );
  }
}