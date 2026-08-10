import {
  Injectable,
  ConflictException,
  UnauthorizedException,
  ForbiddenException,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, MoreThan, In, Not } from 'typeorm';
import { JwtService, JwtSignOptions } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import * as bcrypt from 'bcrypt';
import { randomBytes, randomInt } from 'crypto';

import { User, RoleUtilisateur, StatutCompte, GradeUtilisateur } from './entities/user.entity';
import { ConsentGpsLog, StatutConsentement } from './entities/consent-gps-log.entity';
import { RefreshToken } from './entities/refresh-token.entity';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { ConsentDto } from './dto/consent.dto';
import type { AuthenticatedUser } from '../../common/decorators/current-user.decorator';
import { CreerSansTelephoneDto } from './dto/creer-sans-telephone.dto';

const BCRYPT_ROUNDS = 12;

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
}

@Injectable()
export class AuthService {
  constructor(
    @InjectRepository(User) private usersRepository: Repository<User>,
    @InjectRepository(ConsentGpsLog) private consentRepository: Repository<ConsentGpsLog>,
    @InjectRepository(RefreshToken) private refreshTokenRepository: Repository<RefreshToken>,
    private jwtService: JwtService,
    private configService: ConfigService,
  ) {}

async register(dto: RegisterDto): Promise<{ id: string; statut: StatutCompte }> {
    const existant = await this.usersRepository.findOne({
      where: [{ telephone: dto.telephone }, { email: dto.email }],
    });
    if (existant) {
      throw new ConflictException('Un compte existe déjà avec ce téléphone ou cet email');
    }

    const motDePasseHash = await bcrypt.hash(dto.motDePasse, BCRYPT_ROUNDS);

    // Le grade choisi détermine le rôle technique — 'admin' n'est jamais
    // atteignable depuis l'inscription, uniquement par promotion manuelle.
    const role =
      dto.grade === GradeUtilisateur.RESPONSABLE_DEPARTEMENT
        ? RoleUtilisateur.RESPONSABLE
        : RoleUtilisateur.SERVITEUR;

    const user = this.usersRepository.create({
      nom: dto.nom,
      telephone: dto.telephone ?? null,
      email: dto.email ?? null,
      motDePasseHash,
      role,
      grade: dto.grade,
      departementId: dto.departementId,
      congregationId: dto.congregationId,
      statut: StatutCompte.EN_ATTENTE_VALIDATION,
    });

    const saved = await this.usersRepository.save(user);
    return { id: saved.id, statut: saved.statut };
  }
  
  async creerSansTelephone(
    dto: CreerSansTelephoneDto,
    acteur: AuthenticatedUser,
  ): Promise<{ id: string }> {
    if (acteur.role !== RoleUtilisateur.ADMIN) {
      if (!acteur.departementId || dto.departementId !== acteur.departementId) {
        throw new ForbiddenException('Vous ne pouvez créer un compte que dans votre propre département.');
      }
    }

    if (dto.telephone || dto.email) {
      const existant = await this.usersRepository.findOne({
        where: [{ telephone: dto.telephone }, { email: dto.email }],
      });
      if (existant) {
        throw new ConflictException('Un compte existe déjà avec ce téléphone ou cet email');
      }
    }

    const motDePasseAleatoire = randomBytes(32).toString('hex');
    const motDePasseHash = await bcrypt.hash(motDePasseAleatoire, BCRYPT_ROUNDS);

    const user = this.usersRepository.create({
      nom: dto.nom,
      telephone: dto.telephone ?? null,
      email: dto.email ?? null,
      motDePasseHash,
      role: RoleUtilisateur.SERVITEUR,
      grade: GradeUtilisateur.MEMBRE,
      departementId: dto.departementId,
      congregationId: dto.congregationId,
      statut: StatutCompte.ACTIF,
      validePar: acteur.userId,
      valideLe: new Date(),
    });

    const saved = await this.usersRepository.save(user);
    return { id: saved.id };
  }

  async login(dto: LoginDto): Promise<TokenPair> {
    // On sélectionne explicitement le hash (select: false par défaut sur l'entité)
    const user = await this.usersRepository
      .createQueryBuilder('user')
      .addSelect('user.motDePasseHash')
      .where('user.telephone = :id OR user.email = :id', { id: dto.identifiant })
      .getOne();

    if (!user) {
      throw new UnauthorizedException('Identifiants invalides');
    }

    // Vérifier le statut AVANT de comparer le mot de passe : évite de révéler
    // si le mot de passe est correct pour un compte suspendu, et court-circuite
    // les tentatives inutiles sur des comptes non actifs.
    if (user.statut === StatutCompte.SUSPENDU) {
      throw new ForbiddenException('Ce compte a été suspendu');
    }
    if (user.statut === StatutCompte.EN_ATTENTE_VALIDATION) {
      throw new ForbiddenException("Ce compte est en attente de validation par un responsable");
    }

    const motDePasseValide = await bcrypt.compare(dto.motDePasse, user.motDePasseHash);
    if (!motDePasseValide) {
      throw new UnauthorizedException('Identifiants invalides');
    }

    return this.issueTokenPair(user);
  }

  async refresh(presentedRefreshToken: string): Promise<TokenPair> {
    let payload: { sub: string };
    try {
      payload = this.jwtService.verify(presentedRefreshToken, {
        secret: this.configService.get<string>('JWT_REFRESH_SECRET'),
      });
    } catch {
      throw new UnauthorizedException('Refresh token invalide ou expiré');
    }
    const userId = payload.sub;

    const candidats = await this.refreshTokenRepository.find({
      where: { userId, revoked: false, expiresAt: MoreThan(new Date()) },
    });

    // On compare le token présenté au hash de chaque token valide non expiré
    // (nécessaire car bcrypt ne permet pas de requêter directement par hash).
    let tokenTrouve: RefreshToken | null = null;
    for (const candidat of candidats) {
      if (await bcrypt.compare(presentedRefreshToken, candidat.tokenHash)) {
        tokenTrouve = candidat;
        break;
      }
    }

    if (!tokenTrouve) {
      throw new UnauthorizedException('Refresh token invalide ou expiré');
    }

    // Rotation : le token utilisé est immédiatement révoqué, qu'il soit
    // remplacé avec succès ou non — un refresh token ne sert qu'une fois.
    tokenTrouve.revoked = true;
    await this.refreshTokenRepository.save(tokenTrouve);

    const user = await this.usersRepository.findOne({ where: { id: userId } });
    if (!user || user.statut !== StatutCompte.ACTIF) {
      throw new UnauthorizedException('Compte non actif');
    }

    return this.issueTokenPair(user);
  }

  async logout(presentedRefreshToken: string): Promise<void> {
    let payload: { sub: string };
    try {
      payload = this.jwtService.verify(presentedRefreshToken, {
        secret: this.configService.get<string>('JWT_REFRESH_SECRET'),
      });
    } catch {
      return; // token déjà invalide/expiré : rien à révoquer, on ne fait pas échouer le logout
    }

    const candidats = await this.refreshTokenRepository.find({
      where: { userId: payload.sub, revoked: false },
    });
    for (const candidat of candidats) {
      if (await bcrypt.compare(presentedRefreshToken, candidat.tokenHash)) {
        candidat.revoked = true;
        await this.refreshTokenRepository.save(candidat);
        break;
      }
    }
  }

  /**
   * Toujours un INSERT, jamais un UPDATE — voir le commentaire sur
   * l'entité ConsentGpsLog. C'est le seul point d'entrée du consentement.
   */
  async setConsent(userId: string, dto: ConsentDto): Promise<ConsentGpsLog> {
    const log = this.consentRepository.create({
      userId,
      statut: dto.statut,
      versionPolitiqueConfidentialite: dto.versionPolitiqueConfidentialite,
      dateAction: new Date(),
    });
    return this.consentRepository.save(log);
  }

  async getConsentActuel(userId: string): Promise<ConsentGpsLog | null> {
    return this.consentRepository.findOne({
      where: { userId },
      order: { dateAction: 'DESC' },
    });
  }

/**
   * Règle de validation :
   *  - l'admin peut toujours valider n'importe quel compte ;
   *  - un responsable ne peut valider que les comptes de grade "membre"
   *    de SON PROPRE département — jamais un autre responsable, et jamais
   *    hors de son département. Les comptes "responsable_departement"
   *    ne peuvent être validés que par l'admin (c'est cette validation-là
   *    qui les rend eux-mêmes validateurs pour leur département).
   */
async validateAccount(targetUserId: string, validateur: AuthenticatedUser): Promise<User> {
    const user = await this.usersRepository.findOne({ where: { id: targetUserId } });
    if (!user) throw new NotFoundException('Utilisateur introuvable');

    if (validateur.role !== RoleUtilisateur.ADMIN) {
      if (!validateur.departementId || user.departementId !== validateur.departementId) {
        throw new ForbiddenException("Vous ne pouvez valider que les comptes de votre département.");
      }
    }

    user.statut = StatutCompte.ACTIF;
    user.validePar = validateur.userId;
    user.valideLe = new Date();
    return this.usersRepository.save(user);
  }

  /**
   * Affecte un utilisateur à un département/équipe. Même règle de portée
   * que validateAccount : un responsable ne peut agir que sur les comptes
   * déjà dans son propre département — jamais déplacer quelqu'un vers un
   * autre département.
   */
  async affecterUtilisateur(
    targetUserId: string,
    departementId: string | null,
    equipeId: string | null,
    validateur: AuthenticatedUser,
  ): Promise<User> {
    const user = await this.usersRepository.findOne({ where: { id: targetUserId } });
    if (!user) throw new NotFoundException('Utilisateur introuvable');

    if (validateur.role !== RoleUtilisateur.ADMIN) {
      if (!validateur.departementId || user.departementId !== validateur.departementId) {
        throw new ForbiddenException("Vous ne pouvez affecter que les comptes de votre département.");
      }
      if (departementId && departementId !== validateur.departementId) {
        throw new ForbiddenException('Vous ne pouvez pas déplacer un compte vers un autre département.');
      }
    }

    user.departementId = departementId;
    user.equipeId = equipeId;
    return this.usersRepository.save(user);
  }

  async getDepartementIdUtilisateur(userId: string): Promise<string | null> {
    const user = await this.usersRepository.findOne({ where: { id: userId } });
    return user?.departementId ?? null;
  }

  async getUserIdsParDepartement(departementId: string): Promise<string[]> {
    const utilisateurs = await this.usersRepository.find({
      where: { departementId },
      select: ['id'],
    });
    return utilisateurs.map((u) => u.id);
  }

  async getUserIdsFiltres(departementId?: string, congregationId?: string): Promise<string[] | null> {
    if (!departementId && !congregationId) return null;
    const where: Record<string, string> = {};
    if (departementId) where.departementId = departementId;
    if (congregationId) where.congregationId = congregationId;
    const utilisateurs = await this.usersRepository.find({ where, select: ['id'] });
    return utilisateurs.map((u) => u.id);
  }

  async supprimerUtilisateur(targetUserId: string, acteur: AuthenticatedUser): Promise<void> {
    const user = await this.usersRepository.findOne({ where: { id: targetUserId } });
    if (!user) throw new NotFoundException('Utilisateur introuvable');

    if (acteur.role !== RoleUtilisateur.ADMIN) {
      if (!acteur.departementId || user.departementId !== acteur.departementId) {
        throw new ForbiddenException('Vous ne pouvez supprimer que les comptes de votre département.');
      }
      if (user.grade !== GradeUtilisateur.MEMBRE) {
        throw new ForbiddenException('Vous ne pouvez supprimer que des comptes membres.');
      }
    }

    user.statut = StatutCompte.SUSPENDU;
    await this.usersRepository.save(user);
  }

  async reinitialiserMotDePasse(
    targetUserId: string,
    acteur: AuthenticatedUser,
  ): Promise<{ motDePasseTemporaire: string }> {
    const user = await this.usersRepository.findOne({ where: { id: targetUserId } });
    if (!user) throw new NotFoundException('Utilisateur introuvable');

    if (acteur.role !== RoleUtilisateur.ADMIN) {
      if (!acteur.departementId || user.departementId !== acteur.departementId) {
        throw new ForbiddenException('Vous ne pouvez réinitialiser que les comptes de votre département.');
      }
      if (user.grade !== GradeUtilisateur.MEMBRE) {
        throw new ForbiddenException('Vous ne pouvez réinitialiser que des comptes membres.');
      }
    }

    const motDePasseTemporaire = this.genererMotDePasseLisible();
    user.motDePasseHash = await bcrypt.hash(motDePasseTemporaire, BCRYPT_ROUNDS);
    await this.usersRepository.save(user);

    return { motDePasseTemporaire };
  }

  async changerMotDePasse(
    userId: string,
    ancienMotDePasse: string,
    nouveauMotDePasse: string,
  ): Promise<void> {
    const user = await this.usersRepository
      .createQueryBuilder('user')
      .addSelect('user.motDePasseHash')
      .where('user.id = :id', { id: userId })
      .getOne();
    if (!user) throw new NotFoundException('Utilisateur introuvable');

    const valide = await bcrypt.compare(ancienMotDePasse, user.motDePasseHash);
    if (!valide) {
      throw new UnauthorizedException('Le mot de passe actuel est incorrect');
    }

    user.motDePasseHash = await bcrypt.hash(nouveauMotDePasse, BCRYPT_ROUNDS);
    await this.usersRepository.save(user);
  }

  private genererMotDePasseLisible(): string {
    const caracteres = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789';
    let mdp = '';
    for (let i = 0; i < 8; i++) {
      mdp += caracteres[randomInt(caracteres.length)];
    }
    return mdp;
  }
  /**
   * Un admin voit tout le monde ; un responsable ne voit que les comptes
   * de son propre département — cohérent avec ce qu'il a le droit de
   * valider/affecter.
   */
async listerUtilisateurs(validateur: AuthenticatedUser): Promise<User[]> {
    if (validateur.role === RoleUtilisateur.ADMIN) {
      return this.usersRepository.find({
        where: { id: Not(validateur.userId), statut: Not(StatutCompte.SUSPENDU) },
        order: { createdAt: 'DESC' },
      });
    }
    return this.usersRepository.find({
      where: {
        departementId: validateur.departementId ?? '__aucun__',
        id: Not(validateur.userId),
        statut: Not(StatutCompte.SUSPENDU),
      },
      order: { createdAt: 'DESC' },
    });
  }
  async changerRole(targetUserId: string, nouveauRole: RoleUtilisateur): Promise<User> {
      const user = await this.usersRepository.findOne({ where: { id: targetUserId } });
      if (!user) throw new NotFoundException('Utilisateur introuvable');
      user.role = nouveauRole;
      return this.usersRepository.save(user);
    }
  async getNomsParIds(ids: string[]): Promise<Record<string, string>> {
    if (ids.length === 0) return {};
    const utilisateurs = await this.usersRepository.find({
      where: { id: In(ids) },
      select: ['id', 'nom'],
    });
    return Object.fromEntries(utilisateurs.map((u) => [u.id, u.nom]));
  }
  // --- privé ---

  private async issueTokenPair(user: User): Promise<TokenPair> {
    const accessToken = this.jwtService.sign(
      { sub: user.id, role: user.role },
      {
        secret: this.configService.get<string>('JWT_ACCESS_SECRET'),
        expiresIn: this.configService.get<string>('JWT_ACCESS_EXPIRES', '15m'),
      } as JwtSignOptions,
    );

    const expiresInDays = parseInt(
      this.configService.get<string>('JWT_REFRESH_EXPIRES_DAYS', '30'),
      10,
    );

    // Le refresh token est maintenant un JWT signé (secret dédié,
    // JWT_REFRESH_SECRET) contenant l'id utilisateur — c'est ce qui permet
    // à /auth/refresh de fonctionner SANS access token valide, contrairement
    // à l'ancienne version qui utilisait une valeur opaque et dépendait donc
    // à tort d'un JwtAuthGuard sur cette route.
    const refreshTokenValue = this.jwtService.sign(
      { sub: user.id },
      {
        secret: this.configService.get<string>('JWT_REFRESH_SECRET'),
        expiresIn: `${expiresInDays}d`,
      } as JwtSignOptions,
    );
    const refreshTokenHash = await bcrypt.hash(refreshTokenValue, BCRYPT_ROUNDS);

    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + expiresInDays);

    await this.refreshTokenRepository.save(
      this.refreshTokenRepository.create({
        userId: user.id,
        tokenHash: refreshTokenHash,
        expiresAt,
        revoked: false,
      }),
    );

    return { accessToken, refreshToken: refreshTokenValue };
  }
}