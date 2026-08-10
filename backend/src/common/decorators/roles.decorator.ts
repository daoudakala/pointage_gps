import { SetMetadata } from '@nestjs/common';
import { RoleUtilisateur } from '../../modules/auth/entities/user.entity';

export const ROLES_KEY = 'roles';
export const Roles = (...roles: RoleUtilisateur[]) => SetMetadata(ROLES_KEY, roles);
