import { Entity, PrimaryGeneratedColumn, Column, CreateDateColumn, UpdateDateColumn } from 'typeorm';

@Entity('zones_geofence')
export class ZoneGeofence {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ length: 120 })
  nom: string;

  @Column({ type: 'uuid', name: 'departement_id', nullable: true })
  departementId: string | null;

  @Column({ type: 'double precision' })
  latitude: number;

  @Column({ type: 'double precision' })
  longitude: number;

  @Column({ name: 'rayon_metres', type: 'int', default: 100 })
  rayonMetres: number;

  @Column({ name: 'temps_minimum_secondes', type: 'int', default: 60 })
  tempsMinimumSecondes: number;

  @Column({ name: 'precision_gps_minimale_metres', type: 'int', default: 50 })
  precisionGpsMinimaleMetres: number;

  @Column({ name: 'horaire_debut', type: 'time', nullable: true })
  horaireDebut: string | null;

  @Column({ name: 'horaire_fin', type: 'time', nullable: true })
  horaireFin: string | null;

  @Column({ default: true })
  actif: boolean;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}
