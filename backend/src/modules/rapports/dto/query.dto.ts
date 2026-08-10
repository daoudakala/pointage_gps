import { IsDateString, IsIn, IsOptional, IsString, IsUUID } from 'class-validator';

export class PeriodeQueryDto {
  @IsOptional()
  @IsDateString()
  dateDebut?: string;

  @IsOptional()
  @IsDateString()
  dateFin?: string;

  @IsOptional()
  @IsUUID()
  departementId?: string;

  @IsOptional()
  @IsUUID()
  congregationId?: string;
}

export class RechercheQueryDto extends PeriodeQueryDto {
  @IsOptional()
  @IsString()
  nom?: string;
}

export class ExportQueryDto extends PeriodeQueryDto {
  @IsIn(['csv', 'xlsx', 'pdf'])
  format: 'csv' | 'xlsx' | 'pdf';
}