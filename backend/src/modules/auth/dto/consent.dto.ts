import { IsEnum, IsString } from 'class-validator';
import { StatutConsentement } from '../entities/consent-gps-log.entity';

export class ConsentDto {
  @IsEnum(StatutConsentement)
  statut: StatutConsentement;

  // Version de la politique de confidentialité affichée à l'utilisateur au moment de l'action
  @IsString()
  versionPolitiqueConfidentialite: string;
}
