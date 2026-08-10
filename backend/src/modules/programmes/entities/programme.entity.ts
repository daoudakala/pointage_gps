import { Entity, PrimaryGeneratedColumn, Column, CreateDateColumn, UpdateDateColumn } from 'typeorm';

export enum TypeProgramme {
  FIXE = 'fixe',
  SPECIAL = 'special',
}

@Entity('programmes')
export class Programme {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ length: 150 })
  nom: string;

  @Column({ type: 'enum', enum: TypeProgramme, enumName: 'type_programme' })
  type: TypeProgramme;

  // 0=dimanche .. 6=samedi — uniquement pour type=FIXE
  @Column({ type: 'smallint', name: 'jour_semaine', nullable: true })
  jourSemaine: number | null;

  // uniquement pour type=SPECIAL
  @Column({ type: 'date', nullable: true })
  date: string | null;

  @Column({ name: 'heure_debut', length: 5 })
  heureDebut: string; // format HH:MM

  @Column({ name: 'heure_fin', length: 5 })
  heureFin: string;

  @Column({ name: 'zone_id', type: 'uuid' })
  zoneId: string;

  @Column({ default: true })
  actif: boolean;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}