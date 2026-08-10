import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';

import { PresenceController } from './presence.controller';
import { PresenceService } from './presence.service';
import { FraudDetectionService } from './fraud-detection.service';
import { Presence } from './entities/presence.entity';
import { ZoneGeofence } from './entities/zone-geofence.entity';
import { AuthModule } from '../auth/auth.module';
import { OrganisationModule } from '../organisation/organisation.module';
import { ProgrammesModule } from '../programmes/programmes.module';

@Module({
  imports: [
    TypeOrmModule.forFeature([Presence, ZoneGeofence]),
    AuthModule,
    OrganisationModule,
    ProgrammesModule,
  ],
  controllers: [PresenceController],
  providers: [PresenceService, FraudDetectionService],
  exports: [PresenceService],
})
export class PresenceModule {}