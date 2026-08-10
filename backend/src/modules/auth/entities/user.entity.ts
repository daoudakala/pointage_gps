import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  CreateDateColumn,
  UpdateDateColumn,
} from 'typeorm';

export enum RoleUtilisateur {
  ADMIN = 'admin',
  RESPONSABLE = 'responsable',
  SERVITEUR = 'serviteur',
  PASTEUR = 'pasteur',
}

export enum StatutCompte {
  EN_ATTENTE_VALIDATION = 'en_attente_validation',
  ACTIF = 'actif',
  SUSPENDU = 'suspendu',
}

/**
 * Le grade est ce que la personne choisit à l'inscription (position dans
 * l'organisation) ; le rôle (RoleUtilisateur) est ce qui pilote les
 * autorisations techniques. Le grade détermine le rôle attribué
 * automatiquement (cf. AuthService.register). 'admin' n'est jamais
 * choisi à l'inscription, seulement promu manuellement.
 */
export enum GradeUtilisateur {
  MEMBRE = 'membre',
  RESPONSABLE_DEPARTEMENT = 'responsable_departement',
}

@Entity('users')
export class User {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ length: 150 })
  nom: string;

  @Column({ type: 'varchar', length: 20, unique: true, nullable: true })
  telephone: string | null;

  @Column({ type: 'varchar', length: 150, unique: true, nullable: true })
  email: string | null;

  @Column({ name: 'mot_de_passe_hash', length: 255, select: false })
  motDePasseHash: string;

  @Column({ type: 'enum', enum: RoleUtilisateur, default: RoleUtilisateur.SERVITEUR })
  role: RoleUtilisateur;

  @Column({ type: 'enum', enum: StatutCompte, default: StatutCompte.EN_ATTENTE_VALIDATION })
  statut: StatutCompte;

  @Column({ type: 'uuid', name: 'departement_id', nullable: true })
  departementId: string | null;

  @Column({ type: 'uuid', name: 'equipe_id', nullable: true })
  equipeId: string | null;

  @Column({ type: 'enum', enum: GradeUtilisateur, enumName: 'grade_utilisateur', default: GradeUtilisateur.MEMBRE })
  grade: GradeUtilisateur;

  @Column({ type: 'uuid', name: 'congregation_id', nullable: true })
  congregationId: string | null;

  @Column({ type: 'varchar', length: 120, nullable: true })
  fonction: string | null;

  @Column({ type: 'uuid', name: 'valide_par', nullable: true })
  validePar: string | null;

  @Column({ name: 'valide_le', type: 'timestamptz', nullable: true })
  valideLe: Date | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}