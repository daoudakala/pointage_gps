import { Controller, Get, Post, Patch, Body, Param, Query, UseGuards } from '@nestjs/common';

import { NotificationsService } from './notifications.service';
import { AbsencesService } from './absences.service';
import { PermissionsService } from './permissions.service';
import { CreateAbsenceDto } from './dto/create-absence.dto';
import { TraiterAbsenceDto } from './dto/traiter-absence.dto';
import { CreatePermissionDto } from './dto/create-permission.dto';
import { TraiterPermissionDto } from './dto/traiter-permission.dto';
import { StatutDemande } from './entities/demande.enums';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import type { AuthenticatedUser } from '../../common/decorators/current-user.decorator';
import { RoleUtilisateur } from '../auth/entities/user.entity';
import { AuthService } from '../auth/auth.service';

@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('api/v1')
export class NotificationsController {
  constructor(
    private readonly notificationsService: NotificationsService,
    private readonly absencesService: AbsencesService,
    private readonly permissionsService: PermissionsService,
    private readonly authService: AuthService,
  ) {}

  private async idsScope(user: AuthenticatedUser): Promise<string[] | undefined> {
    if (user.role === RoleUtilisateur.ADMIN) return undefined;
    if (!user.departementId) return [];
    return this.authService.getUserIdsParDepartement(user.departementId);
  }

  // --- Notifications ---

  @Get('notifications')
  mesNotifications(@CurrentUser() user: AuthenticatedUser) {
    return this.notificationsService.mesNotifications(user.userId);
  }

  @Patch('notifications/:id/lu')
  marquerLue(@Param('id') id: string, @CurrentUser() user: AuthenticatedUser) {
    return this.notificationsService.marquerLue(id, user.userId);
  }

  // --- Absences ---

  @Get('absences')
  mesAbsences(@CurrentUser() user: AuthenticatedUser) {
    return this.absencesService.listerParUtilisateur(user.userId);
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('absences/en-attente')
  async absencesEnAttente(@CurrentUser() user: AuthenticatedUser) {
    return this.absencesService.enAttente(await this.idsScope(user));
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('absences/traitees')
  async absencesTraitees(@Query('statut') statut: StatutDemande | undefined, @CurrentUser() user: AuthenticatedUser) {
    return this.absencesService.traitees(statut, await this.idsScope(user));
  }

  @Post('absences')
  declarerAbsence(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateAbsenceDto) {
    return this.absencesService.declarer(user.userId, dto);
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Patch('absences/:id')
  traiterAbsence(
    @Param('id') id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: TraiterAbsenceDto,
  ) {
    return this.absencesService.traiter(id, user.userId, dto);
  }

  // --- Demandes de permission ---

  @Post('permissions')
  soumettrePermission(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreatePermissionDto) {
    return this.permissionsService.soumettre(user.userId, dto);
  }

  @Get('permissions/mine')
  mesPermissions(@CurrentUser() user: AuthenticatedUser) {
    return this.permissionsService.listerParUtilisateur(user.userId);
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Patch('permissions/:id')
  traiterPermission(
    @Param('id') id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: TraiterPermissionDto,
  ) {
    return this.permissionsService.traiter(id, user.userId, dto);
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('permissions')
  async listerPermissions(@CurrentUser() user: AuthenticatedUser) {
    return this.permissionsService.enAttente(await this.idsScope(user));
  }

  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('permissions/traitees')
  async permissionsTraitees(
    @Query('statut') statut: StatutDemande | undefined,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.permissionsService.traitees(statut, await this.idsScope(user));
  }
}