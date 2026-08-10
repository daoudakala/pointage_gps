import { IsIn } from 'class-validator';

export class TraiterAbsenceDto {
  @IsIn(['validee', 'refusee'])
  statut: 'validee' | 'refusee';
}