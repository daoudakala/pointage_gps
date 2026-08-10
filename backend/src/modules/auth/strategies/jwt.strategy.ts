import { Injectable, UnauthorizedException } from '@nestjs/common';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { User, StatutCompte } from '../entities/user.entity';

interface JwtPayload {
  sub: string; // userId
  role: string;
}

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy) {
  constructor(
    configService: ConfigService,
  @InjectRepository(User) private usersRepository: Repository<User>,
  ) {
  const secret = configService.get<string>('JWT_ACCESS_SECRET');
  if (!secret) {
    throw new Error("JWT_ACCESS_SECRET manquant dans les variables d'environnement");
  }
    super({
    jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
    ignoreExpiration: false,
    secretOrKey: secret,
  });
  }

  // Exécuté automatiquement après vérification de la signature/expiration du token.
  // Ce qui est retourné ici devient request.user (voir current-user.decorator.ts).
  async validate(payload: JwtPayload) {
    const user = await this.usersRepository.findOne({ where: { id: payload.sub } });

    if (!user) {
      throw new UnauthorizedException('Utilisateur introuvable');
    }
    if (user.statut !== StatutCompte.ACTIF) {
      // Un token émis avant une suspension ne doit plus donner accès
      throw new UnauthorizedException('Compte non actif');
    }

    return { userId: user.id, role: user.role, equipeId: user.equipeId, departementId: user.departementId };
  }
}
