import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';

import { RapportsController } from './rapports.controller';
import { RapportsService } from './rapports.service';
import { Presence } from '../presence/entities/presence.entity';
import { Absence } from '../notifications/entities/absence.entity';
import { DemandePermission } from '../notifications/entities/demande-permission.entity';
import { AuthModule } from '../auth/auth.module';

@Module({
  imports: [TypeOrmModule.forFeature([Presence, Absence, DemandePermission]), AuthModule],
  controllers: [RapportsController],
  providers: [RapportsService],
})
export class RapportsModule {}