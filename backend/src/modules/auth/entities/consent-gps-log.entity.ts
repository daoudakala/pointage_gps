import { Entity, PrimaryGeneratedColumn, Column, CreateDateColumn, Index } from 'typeorm';

export enum StatutConsentement {
  ACCORDE = 'accorde',
  RETIRE = 'retire',
}

/**
 * Table append-only : on ne fait jamais d'UPDATE sur cette table,
 * uniquement des INSERT. C'est ce qui garantit la traçabilité du
 * consentement exigée par la loi ivoirienne n° 2013-450 (cf. section 17
 * du cahier des charges). Ne jamais ajouter de méthode "update" dans le
 * repository pour cette entité.
 */
@Entity('consent_gps_logs')
@Index(['userId', 'dateAction'])
export class ConsentGpsLog {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ name: 'user_id' })
  userId: string;

  @Column({ type: 'enum', enum: StatutConsentement })
  statut: StatutConsentement;

  @Column({ name: 'version_politique_confidentialite', length: 20 })
  versionPolitiqueConfidentialite: string;

  @Column({ name: 'date_action', type: 'timestamptz' })
  dateAction: Date;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;
}
