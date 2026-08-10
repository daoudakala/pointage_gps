import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';

import { NotificationsController } from './notifications.controller';
import { NotificationsService } from './notifications.service';
import { AbsencesService } from './absences.service';
import { PermissionsService } from './permissions.service';
import { FcmService } from './fcm.service';
import { Notification } from './entities/notification.entity';
import { Absence } from './entities/absence.entity';
import { DemandePermission } from './entities/demande-permission.entity';
import { AuthModule } from '../auth/auth.module';

@Module({
  imports: [TypeOrmModule.forFeature([Notification, Absence, DemandePermission]), AuthModule],
  controllers: [NotificationsController],
  providers: [NotificationsService, AbsencesService, PermissionsService, FcmService],
  exports: [NotificationsService],
})
export class NotificationsModule {}