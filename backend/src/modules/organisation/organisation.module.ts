import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';

import { OrganisationController } from './organisation.controller';
import { PublicOrganisationController } from './public-organisation.controller';
import { OrganisationService } from './organisation.service';
import { Departement } from './entities/departement.entity';
import { Equipe } from './entities/equipe.entity';
import { Congregation } from './entities/congregation.entity';

@Module({
  imports: [TypeOrmModule.forFeature([Departement, Equipe, Congregation])],
  controllers: [OrganisationController, PublicOrganisationController],
  providers: [OrganisationService],
  exports: [OrganisationService],
})
export class OrganisationModule {}