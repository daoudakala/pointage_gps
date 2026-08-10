import { IsIn, IsString, MinLength } from 'class-validator';

export class ValiderPresenceDto {
  @IsIn(['valide_responsable', 'rejete'])
  decision: 'valide_responsable' | 'rejete';

  // Le motif est obligatoire : c'est ce qui alimente la traçabilité
  // exigée par la conformité (cf. section 16 du cahier des charges)
  @IsString()
  @MinLength(5, { message: 'Le motif doit être renseigné (au moins 5 caractères)' })
  motif: string;
}
