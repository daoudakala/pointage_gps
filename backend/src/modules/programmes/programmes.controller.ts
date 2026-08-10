import { Controller, Get, Post, Patch, Delete, Body, Param, UseGuards } from '@nestjs/common';

import { ProgrammesService } from './programmes.service';
import { CreateProgrammeDto, UpdateProgrammeDto } from './dto/programme.dto';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { RoleUtilisateur } from '../auth/entities/user.entity';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
@Controller('api/v1/programmes')
export class ProgrammesController {
  constructor(private readonly programmesService: ProgrammesService) {}

  @Get()
  lister() {
    return this.programmesService.lister();
  }

  @Post()
  creer(@Body() dto: CreateProgrammeDto) {
    return this.programmesService.creer(dto);
  }

  @Patch(':id')
  modifier(@Param('id') id: string, @Body() dto: UpdateProgrammeDto) {
    return this.programmesService.modifier(id, dto);
  }

  @Delete(':id')
  desactiver(@Param('id') id: string) {
    return this.programmesService.desactiver(id);
  }
}