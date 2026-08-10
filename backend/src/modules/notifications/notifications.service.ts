import { Injectable, ForbiddenException, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

import { Notification, TypeNotification } from './entities/notification.entity';
import { FcmService } from './fcm.service';

@Injectable()
export class NotificationsService {
  constructor(
    @InjectRepository(Notification) private notificationRepository: Repository<Notification>,
    private fcmService: FcmService,
  ) {}

  /**
   * Point d'entrée unique pour créer + envoyer une notification, utilisé
   * par AbsencesService et PermissionsService à chaque changement de statut.
   */
  async creerEtEnvoyer(
    userId: string,
    type: TypeNotification,
    titre: string,
    message: string,
  ): Promise<Notification> {
    const notification = this.notificationRepository.create({ userId, type, titre, message });
    const enregistree = await this.notificationRepository.save(notification);

    const envoyeAvecSucces = await this.fcmService.envoyer(userId, titre, message);
    if (envoyeAvecSucces) {
      enregistree.envoyeLe = new Date();
      await this.notificationRepository.save(enregistree);
    }

    return enregistree;
  }

  async mesNotifications(userId: string): Promise<Notification[]> {
    return this.notificationRepository.find({
      where: { userId },
      order: { createdAt: 'DESC' },
    });
  }

  async marquerLue(id: string, userId: string): Promise<Notification> {
    const notification = await this.notificationRepository.findOne({ where: { id } });
    if (!notification) throw new NotFoundException('Notification introuvable');
    if (notification.userId !== userId) {
      throw new ForbiddenException("Cette notification n'appartient pas à cet utilisateur");
    }
    notification.lu = true;
    return this.notificationRepository.save(notification);
  }
}