import { Injectable, NotImplementedException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, In } from 'typeorm';

import { Presence, StatutFraude } from '../presence/entities/presence.entity';
import { Absence } from '../notifications/entities/absence.entity';
import { DemandePermission } from '../notifications/entities/demande-permission.entity';
import { StatutDemande } from '../notifications/entities/demande.enums';
import { AuthService } from '../auth/auth.service';

export interface DashboardData {
  presences: {
    total: number;
    normales: number;
    suspectes: number;
    validees: number;
    rejetees: number;
    retards: number;
  };
  absences: {
    enAttente: number;
    justifiees: number;
    nonJustifiees: number;
  };
  permissions: {
    enAttente: number;
  };
}

@Injectable()
export class RapportsService {
  constructor(
    @InjectRepository(Presence) private presenceRepository: Repository<Presence>,
    @InjectRepository(Absence) private absenceRepository: Repository<Absence>,
    @InjectRepository(DemandePermission)
    private permissionRepository: Repository<DemandePermission>,
    private authService: AuthService,
  ) {}

  async dashboard(
    dateDebutParam?: string,
    dateFinParam?: string,
    departementId?: string,
    congregationId?: string,
  ): Promise<DashboardData> {
    const dateFin = dateFinParam ?? new Date().toISOString().slice(0, 10);
    const debutParDefaut = new Date(dateFin);
    debutParDefaut.setDate(debutParDefaut.getDate() - 30);
    const dateDebut = dateDebutParam ?? debutParDefaut.toISOString().slice(0, 10);

    const idsUtilisateurs = await this.authService.getUserIdsFiltres(departementId, congregationId);

    const filtrePeriode = this.construireFiltrePeriode('presence', dateDebut, dateFin);

    const presenceQb = this.presenceRepository.createQueryBuilder('presence');
    if (filtrePeriode) presenceQb.where(filtrePeriode.clause, filtrePeriode.params);
    if (idsUtilisateurs) {
      presenceQb.andWhere('presence.userId IN (:...ids)', { ids: idsUtilisateurs.length ? idsUtilisateurs : [null] });
    }

    const [total, normales, suspectes, validees, rejetees, retards] = await Promise.all([
      presenceQb.clone().getCount(),
      presenceQb.clone().andWhere('presence.statutFraude = :s1', { s1: StatutFraude.NORMAL }).getCount(),
      presenceQb.clone().andWhere('presence.statutFraude = :s2', { s2: StatutFraude.SUSPECT }).getCount(),
      presenceQb.clone().andWhere('presence.statutFraude = :s4', { s4: StatutFraude.VALIDE_RESPONSABLE }).getCount(),
      presenceQb.clone().andWhere('presence.statutFraude = :s3', { s3: StatutFraude.REJETE }).getCount(),
      presenceQb.clone().andWhere('presence.retardMinutes > 0').getCount(),
    ]);

    const filtreUserId = idsUtilisateurs ? { userId: In(idsUtilisateurs.length ? idsUtilisateurs : [null]) } : {};

    const absencesEnAttente = await this.absenceRepository.count({
      where: { statut: StatutDemande.EN_ATTENTE, ...filtreUserId },
    });

    const { justifiees, nonJustifiees } = await this.calculerAbsencesJournalieres(
      dateDebut,
      dateFin,
      departementId,
      congregationId,
    );

    const permissionsEnAttente = await this.permissionRepository.count({
      where: { statut: StatutDemande.EN_ATTENTE, ...filtreUserId },
    });

    return {
      presences: { total, normales, suspectes, validees, rejetees, retards },
      absences: {
        enAttente: absencesEnAttente,
        justifiees,
        nonJustifiees,
      },
      permissions: { enAttente: permissionsEnAttente },
    };
  }

private async calculerAbsencesJournalieres(
    dateDebut: string,
    dateFin: string,
    departementId?: string,
    congregationId?: string,
  ): Promise<{ justifiees: number; nonJustifiees: number }> {
    const params: string[] = [dateDebut, dateFin];
    const conditions: string[] = [];
    if (departementId) {
      params.push(departementId);
      conditions.push(`departement_id = $${params.length}`);
    }
    if (congregationId) {
      params.push(congregationId);
      conditions.push(`congregation_id = $${params.length}`);
    }
    const filtreServants = conditions.map((c) => `u.${c}`).join(' AND ');

    const resultat = await this.presenceRepository.manager.query(
      `WITH jours_service_par_dept AS (
         SELECT DISTINCT u2.departement_id, p2.date
         FROM presences p2
         JOIN users u2 ON u2.id = p2.user_id
         WHERE p2.date BETWEEN $1 AND $2
           AND u2.departement_id IS NOT NULL
       ),
       servants AS (
         SELECT id, departement_id FROM users u
         WHERE u.role = 'serviteur' AND u.statut = 'actif' ${filtreServants ? `AND ${filtreServants}` : ''}
       ),
       grille AS (
         SELECT s.id AS user_id, jsd.date
         FROM servants s
         JOIN jours_service_par_dept jsd ON jsd.departement_id = s.departement_id
       )
       SELECT
         COUNT(*) FILTER (WHERE p.id IS NULL AND a.id IS NOT NULL) AS justifiees,
         COUNT(*) FILTER (WHERE p.id IS NULL AND a.id IS NULL) AS non_justifiees
       FROM grille g
       LEFT JOIN presences p ON p.user_id = g.user_id AND p.date = g.date
       LEFT JOIN absences a ON a.user_id = g.user_id
         AND g.date BETWEEN a.date_debut AND a.date_fin AND a.statut = 'validee'`,
      params,
    );

    return {
      justifiees: parseInt(resultat[0]?.justifiees ?? '0', 10),
      nonJustifiees: parseInt(resultat[0]?.non_justifiees ?? '0', 10),
    };
  }

  async recherche(nom?: string, dateDebut?: string, dateFin?: string) {
    const conditions: string[] = [];
    const params: unknown[] = [];

    if (nom) {
      params.push(`%${nom}%`);
      conditions.push(`u.nom ILIKE $${params.length}`);
    }
    if (dateDebut) {
      params.push(dateDebut);
      conditions.push(`p.date >= $${params.length}`);
    }
    if (dateFin) {
      params.push(dateFin);
      conditions.push(`p.date <= $${params.length}`);
    }

    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

    return this.presenceRepository.manager.query(
      `SELECT p.id, p.date, p.heure_arrivee, p.statut_fraude, u.nom, u.telephone
       FROM presences p
       JOIN users u ON u.id = p.user_id
       ${where}
       ORDER BY p.heure_arrivee DESC
       LIMIT 200`,
      params,
    );
  }

  async exporter(format: 'csv' | 'xlsx' | 'pdf', dateDebut?: string, dateFin?: string): Promise<string> {
    if (format === 'xlsx' || format === 'pdf') {
      throw new NotImplementedException(
        `L'export ${format} nécessite l'ajout du paquet ${format === 'xlsx' ? 'exceljs' : 'pdfkit'} au projet (npm install), pas encore fait à ce stade.`,
      );
    }

    const lignes = await this.recherche(undefined, dateDebut, dateFin);
    const entetes = 'nom,telephone,date,heure_arrivee,statut_fraude';
    const corps = lignes
      .map((l: any) =>
        [l.nom, l.telephone, l.date, l.heure_arrivee, l.statut_fraude]
          .map((v: unknown) => `"${String(v ?? '').replace(/"/g, '""')}"`)
          .join(','),
      )
      .join('\n');

    return `${entetes}\n${corps}`;
  }

  async rosterDuJour(date?: string, departementId?: string): Promise<any[]> {
    const dateCible = date ?? new Date().toISOString().slice(0, 10);

    const filtreDepartement = departementId ? 'AND u.departement_id = $2' : '';
    const params = departementId ? [dateCible, departementId] : [dateCible];

    return this.presenceRepository.manager.query(
      `SELECT
         u.id AS user_id, u.nom,
         d.id AS departement_id, d.nom AS departement_nom,
         p.heure_arrivee, p.retard_minutes, p.statut_fraude
       FROM users u
       LEFT JOIN departements d ON d.id = u.departement_id
       LEFT JOIN presences p ON p.user_id = u.id AND p.date = $1
       WHERE u.role = 'serviteur' AND u.statut = 'actif' ${filtreDepartement}
       ORDER BY d.nom NULLS LAST, u.nom`,
      params,
    );
  }

async statistiquesServiteurs(
    dateDebut?: string,
    dateFin?: string,
    departementId?: string,
    congregationId?: string,
  ): Promise<any[]> {
    const fin = dateFin ?? new Date().toISOString().slice(0, 10);
    const debutParDefaut = new Date(fin);
    debutParDefaut.setDate(debutParDefaut.getDate() - 30);
    const debut = dateDebut ?? debutParDefaut.toISOString().slice(0, 10);

    const params: string[] = [debut, fin];
    const conditions: string[] = [];
    if (departementId) {
      params.push(departementId);
      conditions.push(`departement_id = $${params.length}`);
    }
    if (congregationId) {
      params.push(congregationId);
      conditions.push(`congregation_id = $${params.length}`);
    }
    const filtreServants = conditions.map((c) => `u.${c}`).join(' AND ');

    return this.presenceRepository.manager.query(
      `WITH jours_service_par_dept AS (
         SELECT DISTINCT u2.departement_id, p2.date
         FROM presences p2
         JOIN users u2 ON u2.id = p2.user_id
         WHERE p2.date BETWEEN $1 AND $2
           AND u2.departement_id IS NOT NULL
       ),
       servants AS (
         SELECT id, nom, departement_id, congregation_id FROM users u
         WHERE u.role = 'serviteur' AND u.statut = 'actif' ${filtreServants ? `AND ${filtreServants}` : ''}
       ),
       grille AS (
         SELECT s.id AS user_id, s.nom, s.departement_id, s.congregation_id, jsd.date
         FROM servants s
         JOIN jours_service_par_dept jsd ON jsd.departement_id = s.departement_id
       )
       SELECT
         g.user_id, g.nom, g.departement_id, g.congregation_id,
         COUNT(*) FILTER (WHERE p.id IS NOT NULL) AS nombre_presences,
         COUNT(*) FILTER (WHERE p.id IS NOT NULL AND p.retard_minutes > 0) AS nombre_retards,
         COALESCE(SUM(p.retard_minutes) FILTER (WHERE p.id IS NOT NULL), 0) AS minutes_retard_total,
         COUNT(*) FILTER (WHERE p.id IS NULL AND a.id IS NOT NULL) AS absences_justifiees,
         COUNT(*) FILTER (WHERE p.id IS NULL AND a.id IS NULL) AS absences_non_justifiees
       FROM grille g
       LEFT JOIN presences p ON p.user_id = g.user_id AND p.date = g.date
       LEFT JOIN absences a ON a.user_id = g.user_id
         AND g.date BETWEEN a.date_debut AND a.date_fin AND a.statut = 'validee'
       GROUP BY g.user_id, g.nom, g.departement_id, g.congregation_id
       ORDER BY g.nom`,
      params,
    );
  }

  async ficheServiteur(
    userId: string,
    dateDebutParam?: string,
    dateFinParam?: string,
  ): Promise<{
    presences: { date: string; heureArrivee: string; retardMinutes: number }[];
    absencesJustifiees: string[];
    absencesNonJustifiees: string[];
  }> {
    const dateFin = dateFinParam ?? new Date().toISOString().slice(0, 10);
    const debutParDefaut = new Date(dateFin);
    debutParDefaut.setDate(debutParDefaut.getDate() - 30);
    const dateDebut = dateDebutParam ?? debutParDefaut.toISOString().slice(0, 10);

    const lignes = await this.presenceRepository.manager.query(
      `WITH jours_service AS (
         SELECT DISTINCT p2.date
         FROM presences p2
         JOIN users u2 ON u2.id = p2.user_id
         WHERE p2.date BETWEEN $2 AND $3
           AND u2.departement_id = (SELECT departement_id FROM users WHERE id = $1)
       )
       SELECT
         js.date,
         p.heure_arrivee, p.retard_minutes,
         a.id AS absence_id
       FROM jours_service js
       LEFT JOIN presences p ON p.user_id = $1 AND p.date = js.date
       LEFT JOIN absences a ON a.user_id = $1
         AND js.date BETWEEN a.date_debut AND a.date_fin AND a.statut = 'validee'
       ORDER BY js.date DESC`,
      [userId, dateDebut, dateFin],
    );

    const presences: { date: string; heureArrivee: string; retardMinutes: number }[] = [];
    const absencesJustifiees: string[] = [];
    const absencesNonJustifiees: string[] = [];

    for (const ligne of lignes) {
      const brut = ligne.date as string | Date;
      const date = brut instanceof Date ? brut.toISOString().slice(0, 10) : String(brut).slice(0, 10);
      if (ligne.heure_arrivee) {
        presences.push({
          date,
          heureArrivee: ligne.heure_arrivee,
          retardMinutes: parseInt(ligne.retard_minutes ?? '0', 10),
        });
      } else if (ligne.absence_id) {
        absencesJustifiees.push(date);
      } else {
        absencesNonJustifiees.push(date);
      }
    }

    return { presences, absencesJustifiees, absencesNonJustifiees };
  }

  private construireFiltrePeriode(alias: string, dateDebut?: string, dateFin?: string) {
    if (!dateDebut && !dateFin) return null;
    if (dateDebut && dateFin) {
      return {
        clause: `${alias}.date BETWEEN :dateDebut AND :dateFin`,
        params: { dateDebut, dateFin },
      };
    }
    if (dateDebut) {
      return { clause: `${alias}.date >= :dateDebut`, params: { dateDebut } };
    }
    return { clause: `${alias}.date <= :dateFin`, params: { dateFin } };
  }
}