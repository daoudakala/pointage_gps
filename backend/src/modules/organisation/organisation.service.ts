import { Injectable, NotFoundException, ConflictException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

import { Departement } from './entities/departement.entity';
import { Equipe } from './entities/equipe.entity';
import { CreateDepartementDto, UpdateDepartementDto } from './dto/departement.dto';
import { CreateEquipeDto, UpdateEquipeDto } from './dto/equipe.dto';
import { Congregation } from './entities/congregation.entity';
import { CreateCongregationDto, UpdateCongregationDto } from './dto/congregation.dto';


@Injectable()
export class OrganisationService {
  constructor(
    @InjectRepository(Departement) private departementRepository: Repository<Departement>,
    @InjectRepository(Equipe) private equipeRepository: Repository<Equipe>,
    @InjectRepository(Congregation) private congregationRepository: Repository<Congregation>,
  ) {}

  async listerDepartements(): Promise<Departement[]> {
    return this.departementRepository.find({ order: { nom: 'ASC' } });
  }

  async creerDepartement(dto: CreateDepartementDto): Promise<Departement> {
    const departement = this.departementRepository.create({
      nom: dto.nom,
      heureArriveePrevue: dto.heureArriveePrevue,
      toleranceRetardMinutes: dto.toleranceRetardMinutes ?? 10,
    });
    return this.departementRepository.save(departement);
  }

  async modifierDepartement(id: string, dto: UpdateDepartementDto): Promise<Departement> {
    const departement = await this.departementRepository.findOne({ where: { id } });
    if (!departement) throw new NotFoundException('Département introuvable');
    Object.assign(departement, dto);
    return this.departementRepository.save(departement);
  }

  async obtenirDepartement(id: string): Promise<Departement | null> {
    return this.departementRepository.findOne({ where: { id } });
  }

  async listerEquipes(departementId?: string): Promise<Equipe[]> {
    return this.equipeRepository.find({
      where: departementId ? { departementId } : {},
      order: { nom: 'ASC' },
    });
  }

  async creerEquipe(dto: CreateEquipeDto): Promise<Equipe> {
    const departement = await this.departementRepository.findOne({ where: { id: dto.departementId } });
    if (!departement) throw new NotFoundException('Département introuvable');

    const equipe = this.equipeRepository.create({ nom: dto.nom, departementId: dto.departementId });
    return this.equipeRepository.save(equipe);
  }

  async modifierEquipe(id: string, dto: UpdateEquipeDto): Promise<Equipe> {
    const equipe = await this.equipeRepository.findOne({ where: { id } });
    if (!equipe) throw new NotFoundException('Équipe introuvable');

    if (dto.departementId) {
      const departement = await this.departementRepository.findOne({ where: { id: dto.departementId } });
      if (!departement) throw new ConflictException('Département cible introuvable');
    }

    Object.assign(equipe, dto);
    return this.equipeRepository.save(equipe);
  }

  async supprimerDepartement(id: string): Promise<void> {
    const departement = await this.departementRepository.findOne({ where: { id } });
    if (!departement) throw new NotFoundException('Département introuvable');

    const nombreEquipes = await this.equipeRepository.count({ where: { departementId: id } });
    if (nombreEquipes > 0) {
      throw new ConflictException(
        `Impossible de supprimer : ${nombreEquipes} équipe(s) encore rattachée(s) à ce département.`,
      );
    }

    await this.departementRepository.delete(id);
  }

  async supprimerEquipe(id: string): Promise<void> {
    const equipe = await this.equipeRepository.findOne({ where: { id } });
    if (!equipe) throw new NotFoundException('Équipe introuvable');
    await this.equipeRepository.delete(id);
  }

  // --- Congrégations ---

  async listerCongregations(): Promise<Congregation[]> {
    return this.congregationRepository.find({ order: { nom: 'ASC' } });
  }

  async creerCongregation(dto: CreateCongregationDto): Promise<Congregation> {
    const congregation = this.congregationRepository.create({ nom: dto.nom });
    return this.congregationRepository.save(congregation);
  }

  async modifierCongregation(id: string, dto: UpdateCongregationDto): Promise<Congregation> {
    const congregation = await this.congregationRepository.findOne({ where: { id } });
    if (!congregation) throw new NotFoundException('Congrégation introuvable');
    Object.assign(congregation, dto);
    return this.congregationRepository.save(congregation);
  }

  async supprimerCongregation(id: string): Promise<void> {
    const congregation = await this.congregationRepository.findOne({ where: { id } });
    if (!congregation) throw new NotFoundException('Congrégation introuvable');
    await this.congregationRepository.delete(id);
  }
}