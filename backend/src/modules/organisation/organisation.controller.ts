import { Controller, Get, Post, Patch, Delete, Body, Param, Query, UseGuards } from '@nestjs/common';


import { OrganisationService } from './organisation.service';
import { CreateDepartementDto, UpdateDepartementDto } from './dto/departement.dto';
import { CreateEquipeDto, UpdateEquipeDto } from './dto/equipe.dto';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { RoleUtilisateur } from '../auth/entities/user.entity';
import { CreateCongregationDto, UpdateCongregationDto } from './dto/congregation.dto';
import { Congregation } from './entities/congregation.entity';
import { InjectRepository } from '@nestjs/typeorm/dist/common';
import { Repository } from 'typeorm';

@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('api/v1')
export class OrganisationController {
  constructor(private readonly organisationService: OrganisationService,  @InjectRepository(Congregation) private congregationRepository: Repository<Congregation>) {
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('departements')
  listerDepartements() {
    return this.organisationService.listerDepartements();
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Post('departements')
  creerDepartement(@Body() dto: CreateDepartementDto) {
    return this.organisationService.creerDepartement(dto);
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Patch('departements/:id')
  modifierDepartement(@Param('id') id: string, @Body() dto: UpdateDepartementDto) {
    return this.organisationService.modifierDepartement(id, dto);
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Delete('departements/:id')
  supprimerDepartement(@Param('id') id: string) {
    return this.organisationService.supprimerDepartement(id);
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('equipes')
  listerEquipes(@Query('departementId') departementId?: string) {
    return this.organisationService.listerEquipes(departementId);
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Post('equipes')
  creerEquipe(@Body() dto: CreateEquipeDto) {
    return this.organisationService.creerEquipe(dto);
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Patch('equipes/:id')
  modifierEquipe(@Param('id') id: string, @Body() dto: UpdateEquipeDto) {
    return this.organisationService.modifierEquipe(id, dto);
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Delete('equipes/:id')
  supprimerEquipe(@Param('id') id: string) {
    return this.organisationService.supprimerEquipe(id);
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('congregations')
  listerCongregations() {
    return this.organisationService.listerCongregations();
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Post('congregations')
  creerCongregation(@Body() dto: CreateCongregationDto) {
    return this.organisationService.creerCongregation(dto);
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Patch('congregations/:id')
  modifierCongregation(@Param('id') id: string, @Body() dto: UpdateCongregationDto) {
    return this.organisationService.modifierCongregation(id, dto);
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Delete('congregations/:id')
  supprimerCongregation(@Param('id') id: string) {
    return this.organisationService.supprimerCongregation(id);
  }
}