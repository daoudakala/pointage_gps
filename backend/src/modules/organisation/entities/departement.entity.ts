import { Entity, PrimaryGeneratedColumn, Column, CreateDateColumn, UpdateDateColumn } from 'typeorm';

@Entity('departements')
export class Departement {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ length: 120 })
  nom: string;

  @Column({ name: 'heure_arrivee_prevue', type: 'time' })
  heureArriveePrevue: string;

  @Column({ name: 'tolerance_retard_minutes', type: 'int', default: 10 })
  toleranceRetardMinutes: number;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}