import { Controller, Get, Param, Query, Res, UseGuards } from '@nestjs/common';
import type { Response } from 'express';

import { RapportsService } from './rapports.service';
import { PeriodeQueryDto, RechercheQueryDto, ExportQueryDto } from './dto/query.dto';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import type { AuthenticatedUser } from '../../common/decorators/current-user.decorator';
import { RoleUtilisateur } from '../auth/entities/user.entity';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE, RoleUtilisateur.PASTEUR)
@Controller('api/v1/rapports')
export class RapportsController {
  constructor(private readonly rapportsService: RapportsService) {}

  private resoudreFiltres(
    user: AuthenticatedUser,
    query: { departementId?: string; congregationId?: string },
  ): { departementId?: string; congregationId?: string } {
    if (user.role === RoleUtilisateur.RESPONSABLE) {
      return { departementId: user.departementId ?? undefined, congregationId: undefined };
    }
    return { departementId: query.departementId, congregationId: query.congregationId };
  }

  @Get('dashboard')
  dashboard(@Query() query: PeriodeQueryDto, @CurrentUser() user: AuthenticatedUser) {
    const { departementId, congregationId } = this.resoudreFiltres(user, query);
    return this.rapportsService.dashboard(query.dateDebut, query.dateFin, departementId, congregationId);
  }

  @Get('roster-du-jour')
  rosterDuJour(
    @Query('date') date: string | undefined,
    @Query() query: PeriodeQueryDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    const { departementId } = this.resoudreFiltres(user, query);
    return this.rapportsService.rosterDuJour(date, departementId);
  }

  @Get('statistiques-serviteurs')
  statistiquesServiteurs(@Query() query: PeriodeQueryDto, @CurrentUser() user: AuthenticatedUser) {
    const { departementId, congregationId } = this.resoudreFiltres(user, query);
    return this.rapportsService.statistiquesServiteurs(
      query.dateDebut,
      query.dateFin,
      departementId,
      congregationId,
    );
  }

  @Get('fiche-serviteur/:userId')
  ficheServiteur(@Param('userId') userId: string, @Query() query: PeriodeQueryDto) {
    return this.rapportsService.ficheServiteur(userId, query.dateDebut, query.dateFin);
  }

  @Get('recherche')
  recherche(@Query() query: RechercheQueryDto) {
    return this.rapportsService.recherche(query.nom, query.dateDebut, query.dateFin);
  }

  @Get('export')
  async exporter(@Query() query: ExportQueryDto, @Res() res: Response) {
    const contenu = await this.rapportsService.exporter(query.format, query.dateDebut, query.dateFin);

    res.setHeader('Content-Type', 'text/csv; charset=utf-8');
    res.setHeader('Content-Disposition', 'attachment; filename="export-presences.csv"');
    res.send(contenu);
  }
}