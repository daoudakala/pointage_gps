import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  CreateDateColumn,
  UpdateDateColumn,
  ManyToOne,
  JoinColumn,
  Unique,
} from 'typeorm';
import { ZoneGeofence } from './zone-geofence.entity';

export enum ModeValidationPresence {
  AUTOMATIQUE = 'automatique',
  CONFIRMATION_MANUELLE = 'confirmation_manuelle',
  CORRECTION_RESPONSABLE = 'correction_responsable',
  SAISIE_RESPONSABLE = 'saisie_responsable',
}

export enum StatutFraude {
  NORMAL = 'normal',
  SUSPECT = 'suspect',
  VALIDE_RESPONSABLE = 'valide_responsable',
  REJETE = 'rejete',
}

@Entity('presences')
@Unique(['clientEventId'])
export class Presence {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  // Généré côté mobile à l'écriture locale — garantit l'idempotence
  // (cf. Architecture_Frontend_Pointage_GPS.md, section 4)
  @Column({ type: 'uuid', name: 'client_event_id' })
  clientEventId: string;

  @Column({ type: 'uuid', name: 'user_id' })
  userId: string;

  @Column({ type: 'uuid', name: 'zone_id' })
  zoneId: string;

  @ManyToOne(() => ZoneGeofence, { onDelete: 'RESTRICT' })
  @JoinColumn({ name: 'zone_id' })
  zone?: ZoneGeofence;

  @Column({ type: 'uuid', name: 'programme_id', nullable: true })
  programmeId: string | null;
  
  @Column({ type: 'date' })
  date: string;

  @Column({ name: 'heure_arrivee', type: 'timestamptz' })
  heureArrivee: Date;

  @Column({ name: 'heure_depart', type: 'timestamptz', nullable: true })
  heureDepart: Date | null;

  @Column({ type: 'double precision' })
  latitude: number;

  @Column({ type: 'double precision' })
  longitude: number;

  @Column({ name: 'precision_gps_metres', type: 'double precision', nullable: true })
  precisionGpsMetres: number | null;

  @Column({ name: 'batterie_pourcentage', type: 'smallint', nullable: true })
  batteriePourcentage: number | null;

  @Column({ type: 'varchar', name: 'version_app', length: 20, nullable: true })
  versionApp: string | null;

  @Column({ name: 'retard_minutes', type: 'int', default: 0 })
  retardMinutes: number;

  @Column({
    type: 'enum',
    enum: ModeValidationPresence,
    enumName: 'mode_validation_presence',
    name: 'mode_validation',
    default: ModeValidationPresence.AUTOMATIQUE,
  })
  modeValidation: ModeValidationPresence;

  @Column({ name: 'position_simulee', default: false })
  positionSimulee: boolean;

  @Column({
    type: 'enum',
    enum: StatutFraude,
    enumName: 'statut_fraude',
    name: 'statut_fraude',
    default: StatutFraude.NORMAL,
  })
  statutFraude: StatutFraude;

  @Column({ type: 'uuid', name: 'traite_par', nullable: true })
  traitePar: string | null;

  @Column({ type: 'text', name: 'motif_traitement', nullable: true })
  motifTraitement: string | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}
