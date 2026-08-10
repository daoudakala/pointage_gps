import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ThrottlerModule } from '@nestjs/throttler';

import { AuthModule } from './modules/auth/auth.module';
import { PresenceModule } from './modules/presence/presence.module';
import { NotificationsModule } from './modules/notifications/notifications.module';
import { RapportsModule } from './modules/rapports/rapports.module';
import { OrganisationModule } from './modules/organisation/organisation.module';
import { ProgrammesModule } from './modules/programmes/programmes.module';
// Le module Rapports sera ajouté ici à l'étape suivante,
// avec le même pattern que ci-dessous.

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),

    TypeOrmModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        type: 'postgres',
        url: config.get<string>('DATABASE_URL'),
        autoLoadEntities: true,
        synchronize: false,
      }),
    }),

    ThrottlerModule.forRoot([{ ttl: 60000, limit: 100 }]),

    AuthModule,
    PresenceModule,
    NotificationsModule,
    RapportsModule,
    OrganisationModule,
    ProgrammesModule,
  ],
})
export class AppModule {}