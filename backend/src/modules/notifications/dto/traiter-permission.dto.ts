import { IsIn, IsString, MinLength, ValidateIf } from 'class-validator';

export class TraiterPermissionDto {
  @IsIn(['validee', 'refusee'])
  statut: 'validee' | 'refusee';

  // Commentaire obligatoire uniquement en cas de refus — même principe que
  // le motif obligatoire sur les pointages suspects (presence.service.ts).
  @ValidateIf((o) => o.statut === 'refusee')
  @IsString()
  @MinLength(5, { message: 'Un commentaire est requis pour justifier un refus' })
  commentaireResponsable?: string;
}