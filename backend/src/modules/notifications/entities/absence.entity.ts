import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  CreateDateColumn,
  UpdateDateColumn,
} from 'typeorm';
import { TypeAbsence, StatutDemande } from './demande.enums';

@Entity('absences')
export class Absence {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ type: 'uuid', name: 'user_id' })
  userId: string;

  @Column({ type: 'enum', enum: TypeAbsence, enumName: 'type_absence' })
  type: TypeAbsence;

  @Column({ name: 'date_debut', type: 'date' })
  dateDebut: string;

  @Column({ name: 'date_fin', type: 'date' })
  dateFin: string;

  @Column({ type: 'text', nullable: true })
  motif: string | null;

  @Column({ type: 'enum', enum: StatutDemande, enumName: 'statut_demande', default: StatutDemande.EN_ATTENTE })
  statut: StatutDemande;

  @Column({ type: 'uuid', name: 'traite_par', nullable: true })
  traitePar: string | null;

  @Column({ name: 'traite_le', type: 'timestamptz', nullable: true })
  traiteLe: Date | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}