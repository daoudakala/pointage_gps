import { Injectable } from '@nestjs/common';
import { Presence } from './entities/presence.entity';
import { ZoneGeofence } from './entities/zone-geofence.entity';

const RAYON_TERRE_METRES = 6371000;

// Vitesse de déplacement au-delà de laquelle un enchaînement de deux
// pointages est jugé physiquement peu plausible (voiture rapide/autoroute
// incluse, avec marge). Un dépassement ne rejette jamais automatiquement
// un pointage — il le marque seulement "suspect" pour arbitrage humain,
// conformément au principe de la section 8 du cahier des charges :
// l'automatisation reste la norme, l'humain n'intervient que sur les cas limites.
const VITESSE_MAX_PLAUSIBLE_KMH = 130;

export interface ResultatAnalyseFraude {
  suspect: boolean;
  motifs: string[];
  distanceZoneMetres: number;
}

@Injectable()
export class FraudDetectionService {
  /**
   * Distance entre deux points GPS, formule de Haversine.
   * Suffisante et largement plus simple à opérer qu'une extension
   * géospatiale dédiée pour un nombre de zones toujours faible
   * (quelques dizaines au plus) — voir la décision prise sur schema.sql.
   */
  distanceMetres(lat1: number, lon1: number, lat2: number, lon2: number): number {
    const toRad = (deg: number) => (deg * Math.PI) / 180;
    const dLat = toRad(lat2 - lat1);
    const dLon = toRad(lon2 - lon1);
    const a =
      Math.sin(dLat / 2) ** 2 +
      Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return RAYON_TERRE_METRES * c;
  }

  analyser(
    nouveauPointage: {
      latitude: number;
      longitude: number;
      positionSimulee?: boolean;
      horodatage: Date;
    },
    zone: ZoneGeofence,
    dernierPointageUtilisateur: Presence | null,
  ): ResultatAnalyseFraude {
    const motifs: string[] = [];

    const distanceZoneMetres = this.distanceMetres(
      nouveauPointage.latitude,
      nouveauPointage.longitude,
      zone.latitude,
      zone.longitude,
    );

    // Marge de tolérance de 20 % au-delà du rayon configuré, pour absorber
    // l'imprécision GPS normale sans générer de faux positifs systématiques
    // (cf. section 19.1 du cahier des charges — précision GPS en intérieur)
    const rayonAvecTolerance = zone.rayonMetres * 1.2;
    if (distanceZoneMetres > rayonAvecTolerance) {
      motifs.push(
        `Position à ${Math.round(distanceZoneMetres)} m du centre de la zone (rayon autorisé : ${zone.rayonMetres} m)`,
      );
    }

    if (nouveauPointage.positionSimulee) {
      motifs.push('Position simulée détectée par le système (mock location)');
    }

    if (dernierPointageUtilisateur) {
      const distanceDepuisDernier = this.distanceMetres(
        dernierPointageUtilisateur.latitude,
        dernierPointageUtilisateur.longitude,
        nouveauPointage.latitude,
        nouveauPointage.longitude,
      );
      const dureeHeures =
        (nouveauPointage.horodatage.getTime() - dernierPointageUtilisateur.createdAt.getTime()) /
        3_600_000;

      if (dureeHeures > 0) {
        const vitesseKmh = distanceDepuisDernier / 1000 / dureeHeures;
        if (vitesseKmh > VITESSE_MAX_PLAUSIBLE_KMH) {
          motifs.push(
            `Déplacement implausible depuis le pointage précédent (~${Math.round(vitesseKmh)} km/h)`,
          );
        }
      }
    }

    return { suspect: motifs.length > 0, motifs, distanceZoneMetres };
  }
}
