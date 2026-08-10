import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Body,
  Param,
  UseGuards,
  HttpCode,
  HttpStatus,
  BadRequestException,
} from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';

import { AuthService } from './auth.service';
import { RegisterDto } from './dto/register.dto';
import { CreerSansTelephoneDto } from './dto/creer-sans-telephone.dto';
import { LoginDto } from './dto/login.dto';
import { ConsentDto } from './dto/consent.dto';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import type { AuthenticatedUser } from '../../common/decorators/current-user.decorator';
import { ChangerMotDePasseDto } from './dto/changer-mot-de-passe.dto';
import { RoleUtilisateur } from './entities/user.entity';

@Controller('api/v1/auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Post('register')
  register(@Body() dto: RegisterDto) {
    return this.authService.register(dto);
  }
  
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Post('users/sans-telephone')
  creerSansTelephone(@Body() dto: CreerSansTelephoneDto, @CurrentUser() user: AuthenticatedUser) {
    return this.authService.creerSansTelephone(dto, user);
  }

  // Throttling renforcé sur le login : 5 tentatives / 15 min (cf. section 5 du doc d'architecture)
  @Throttle({ default: { limit: 5, ttl: 900000 } })
  @Post('login')
  @HttpCode(HttpStatus.OK)
  login(@Body() dto: LoginDto) {
    return this.authService.login(dto);
  }

  @Post('refresh')
  @HttpCode(HttpStatus.OK)
  refresh(@Body('refreshToken') refreshToken: string) {
    return this.authService.refresh(refreshToken);
  }

  @Post('logout')
  @HttpCode(HttpStatus.NO_CONTENT)
  logout(@Body('refreshToken') refreshToken: string) {
    return this.authService.logout(refreshToken);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.SERVITEUR)
  @Get('consent')
  getConsent(@CurrentUser() user: AuthenticatedUser) {
    return this.authService.getConsentActuel(user.userId);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.SERVITEUR)
  @Patch('consent')
  setConsent(@CurrentUser() user: AuthenticatedUser, @Body() dto: ConsentDto) {
    return this.authService.setConsent(user.userId, dto);
  }

 @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Get('users')
  listerUtilisateurs(@CurrentUser() user: AuthenticatedUser) {
    return this.authService.listerUtilisateurs(user);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Patch('users/:id/validate')
  validateAccount(@Param('id') targetUserId: string, @CurrentUser() user: AuthenticatedUser) {
    return this.authService.validateAccount(targetUserId, user);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Patch('users/:id/affectation')
  affecterUtilisateur(
    @Param('id') targetUserId: string,
    @Body('departementId') departementId: string | null,
    @Body('equipeId') equipeId: string | null,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.authService.affecterUtilisateur(targetUserId, departementId ?? null, equipeId ?? null, user);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Delete('users/:id')
  supprimerUtilisateur(@Param('id') targetUserId: string, @CurrentUser() user: AuthenticatedUser) {
    return this.authService.supprimerUtilisateur(targetUserId, user);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.ADMIN, RoleUtilisateur.RESPONSABLE)
  @Patch('users/:id/reinitialiser-mot-de-passe')
  reinitialiserMotDePasse(@Param('id') targetUserId: string, @CurrentUser() user: AuthenticatedUser) {
    return this.authService.reinitialiserMotDePasse(targetUserId, user);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Patch('mot-de-passe')
  changerMotDePasse(@CurrentUser() user: AuthenticatedUser, @Body() dto: ChangerMotDePasseDto) {
    return this.authService.changerMotDePasse(user.userId, dto.ancienMotDePasse, dto.nouveauMotDePasse);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(RoleUtilisateur.ADMIN)
  @Patch('users/:id/role')
  changerRole(@Param('id') targetUserId: string, @Body('role') role: string) {
    if (!Object.values(RoleUtilisateur).includes(role as RoleUtilisateur)) {
      throw new BadRequestException(`Rôle invalide. Valeurs possibles : ${Object.values(RoleUtilisateur).join(', ')}`);
    }
    return this.authService.changerRole(targetUserId, role as RoleUtilisateur);
  }
}