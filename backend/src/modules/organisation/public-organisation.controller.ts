import { Controller, Get } from '@nestjs/common';

import { OrganisationService } from './organisation.service';

@Controller('api/v1/public')
export class PublicOrganisationController {
  constructor(private readonly organisationService: OrganisationService) {}

  @Get('departements')
  async departements() {
    const liste = await this.organisationService.listerDepartements();
    return liste.map((d) => ({ id: d.id, nom: d.nom }));
  }

  @Get('congregations')
  async congregations() {
    const liste = await this.organisationService.listerCongregations();
    return liste.map((c) => ({ id: c.id, nom: c.nom }));
  }
}