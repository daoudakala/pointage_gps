import { Entity, PrimaryGeneratedColumn, Column, CreateDateColumn } from 'typeorm';

export enum TypeNotification {
  RAPPEL_VEILLE = 'rappel_veille',
  RAPPEL_1H = 'rappel_1h',
  RETARD = 'retard',
  PRESENCE_ENREGISTREE = 'presence_enregistree',
  GPS_DESACTIVE = 'gps_desactive',
  CONFIRMATION_MANUELLE_REQUISE = 'confirmation_manuelle_requise',
  CHANGEMENT_STATUT_DEMANDE = 'changement_statut_demande',
}

@Entity('notifications')
export class Notification {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ type: 'uuid', name: 'user_id' })
  userId: string;

  @Column({ type: 'enum', enum: TypeNotification, enumName: 'type_notification' })
  type: TypeNotification;

  @Column({ length: 150 })
  titre: string;

  @Column({ type: 'text' })
  message: string;

  @Column({ default: false })
  lu: boolean;

  @Column({ name: 'envoye_le', type: 'timestamptz', nullable: true })
  envoyeLe: Date | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;
}