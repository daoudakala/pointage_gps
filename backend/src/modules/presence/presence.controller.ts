import { Controller, Get, Post, Patch, Body, Param, Query, UseGuards } from '@nestjs/common';

import { PresenceService } from './presence.service';
import { CreatePresenceDto } from './dto/create-presence.dto';
import { ValiderPresenceDto } from './dto/valider-presence.dto';
import { CorrigerPresenceDto } from './dto/corriger-presence.dto';
import { CreateZoneDto, UpdateZoneDto } from './dto/zone.dto';
import { SaisieManuelleDto } from './dto/saisie-manuelle.dto';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import type { AuthenticatedUser } from '../../common/decorators/current-user.decorator';
import { RoleUtilisateur } from '../auth/entities/user.entity';

@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('api/v1')
export class PresenceController {
  constructor(private readonly presenceService: PresenceService) {}

  @Post('presences')
  creerPointage(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreatePresenceDto) {
    return this.presenceService.creerPointage(user.userId, dto);
  }

  @Post('presences/confirmation-manuelle')
  confirmationManuelle(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreatePresenceDto) {
    return this.presenceService.enregistrerConfirmationManuelle(user.userId, dto);
  }
    @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Post('presences/saisie-manuelle')
  saisieManuelle(@Body() dto: SaisieManuelleDto, @CurrentUser() user: AuthenticatedUser) {
    return this.presenceService.saisieManuelle(dto.userId, dto.programmeId, dto.date, dto.heure, user);
  }

  @Get('presences')
  historique(
    @CurrentUser() user: AuthenticatedUser,
    @Query('userId') userId: string,
    @Query('dateDebut') dateDebut?: string,
    @Query('dateFin') dateFin?: string,
  ) {
    // Un serviteur ne peut consulter que son propre historique ; les rôles
    // admin/responsable peuvent passer un userId arbitraire (scope équipe
    // à affiner une fois le module Organisation disponible).
    const cible = user.role === RoleUtilisateur.SERVITEUR ? user.userId : userId ?? user.userId;
    return this.presenceService.historique(cible, dateDebut, dateFin);
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('presences/a-verifier')
  fileAVerifier() {
    return this.presenceService.fileAVerifier();
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Patch('presences/:id/valider')
  valider(
    @Param('id') id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: ValiderPresenceDto,
  ) {
    return this.presenceService.traiterPointageSuspect(id, user.userId, dto);
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Patch('presences/:id/corriger')
  corriger(
    @Param('id') id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CorrigerPresenceDto,
  ) {
    return this.presenceService.corrigerManuel(id, user.userId, dto);
  }

  // Lecture ouverte à tous les rôles authentifiés : le mobile a besoin de
  // connaître les zones actives pour savoir lesquelles surveiller.
  // L'écriture (création/modification) reste réservée à l'admin.
  @Get('zones')
  listerZones() {
    return this.presenceService.listerZones();
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Post('zones')
  creerZone(@Body() dto: CreateZoneDto) {
    return this.presenceService.creerZone(dto);
  }

  @Roles(RoleUtilisateur.ADMIN)
  @Patch('zones/:id')
  modifierZone(@Param('id') id: string, @Body() dto: UpdateZoneDto) {
    return this.presenceService.modifierZone(id, dto);
  }
}