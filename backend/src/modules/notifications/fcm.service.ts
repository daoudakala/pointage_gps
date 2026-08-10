import { Injectable, Logger } from '@nestjs/common';

/**
 * Ce service est volontairement un stub à ce stade : il n'appelle pas
 * réellement Firebase Cloud Messaging. Le brancher demande un projet
 * Firebase existant côté client + les identifiants de service côté
 * serveur (FCM_SERVER_KEY, ou un compte de service pour firebase-admin),
 * qu'on n'a pas encore configurés.
 *
 * L'interface publique (envoyer) est déjà celle qu'on branchera plus tard —
 * seul le corps de la méthode changera (appel HTTP à FCM via firebase-admin),
 * rien dans NotificationsService n'aura à bouger.
 */
@Injectable()
export class FcmService {
  private readonly logger = new Logger(FcmService.name);

  async envoyer(userId: string, titre: string, message: string): Promise<boolean> {
    // TODO: remplacer par un vrai appel firebase-admin une fois le projet
    // Firebase créé et FCM_SERVER_KEY renseigné dans .env
    this.logger.log(`[STUB] Push à envoyer à ${userId} — "${titre}": ${message}`);
    return true;
  }
}