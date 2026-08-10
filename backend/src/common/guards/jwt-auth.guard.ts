import { Injectable } from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';

// Délègue à la JwtStrategy (voir modules/auth/strategies/jwt.strategy.ts)
@Injectable()
export class JwtAuthGuard extends AuthGuard('jwt') {}
