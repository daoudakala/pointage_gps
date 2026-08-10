import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

import { Programme, TypeProgramme } from './entities/programme.entity';
import { CreateProgrammeDto, UpdateProgrammeDto } from './dto/programme.dto';

@Injectable()
export class ProgrammesService {
  constructor(@InjectRepository(Programme) private programmeRepository: Repository<Programme>) {}

  async lister(): Promise<Programme[]> {
    return this.programmeRepository.find({ where: { actif: true }, order: { nom: 'ASC' } });
  }

  async trouver(id: string): Promise<Programme | null> {
    return this.programmeRepository.findOne({ where: { id } });
  }
  async creer(dto: CreateProgrammeDto): Promise<Programme> {
    if (dto.type === TypeProgramme.FIXE && dto.jourSemaine === undefined) {
      throw new BadRequestException('jourSemaine est requis pour un programme fixe');
    }
    if (dto.type === TypeProgramme.SPECIAL && !dto.date) {
      throw new BadRequestException('date est requise pour un programme spécial');
    }
    if (dto.heureFin <= dto.heureDebut) {
      throw new BadRequestException("L'heure de fin doit être après l'heure de début");
    }

    const programme = this.programmeRepository.create({
      nom: dto.nom,
      type: dto.type,
      jourSemaine: dto.type === TypeProgramme.FIXE ? dto.jourSemaine : null,
      date: dto.type === TypeProgramme.SPECIAL ? dto.date : null,
      heureDebut: dto.heureDebut,
      heureFin: dto.heureFin,
      zoneId: dto.zoneId,
    });
    return this.programmeRepository.save(programme);
  }

  async modifier(id: string, dto: UpdateProgrammeDto): Promise<Programme> {
    const programme = await this.programmeRepository.findOne({ where: { id } });
    if (!programme) throw new NotFoundException('Programme introuvable');

    const heureDebut = dto.heureDebut ?? programme.heureDebut;
    const heureFin = dto.heureFin ?? programme.heureFin;
    if (heureFin <= heureDebut) {
      throw new BadRequestException("L'heure de fin doit être après l'heure de début");
    }

    Object.assign(programme, dto);
    return this.programmeRepository.save(programme);
  }

  async desactiver(id: string): Promise<void> {
    const programme = await this.programmeRepository.findOne({ where: { id } });
    if (!programme) throw new NotFoundException('Programme introuvable');
    programme.actif = false;
    await this.programmeRepository.save(programme);
  }

  async trouverProgrammePourPointage(zoneId: string, date: string, heure: string): Promise<string | null> {
    const jourSemaine = new Date(`${date}T00:00:00Z`).getUTCDay();

    const candidats = await this.programmeRepository
      .createQueryBuilder('p')
      .where('p.actif = true')
      .andWhere('p.zoneId = :zoneId', { zoneId })
      .andWhere('p.heureDebut <= :heure AND p.heureFin >= :heure', { heure })
      .andWhere(
        '((p.type = :fixe AND p.jourSemaine = :jourSemaine) OR (p.type = :special AND p.date = :date))',
        { fixe: TypeProgramme.FIXE, special: TypeProgramme.SPECIAL, jourSemaine, date },
      )
      .getMany();

    if (candidats.length === 0) return null;
    if (candidats.length === 1) return candidats[0].id;

    const versMinutes = (h: string) => {
      const [heures, minutes] = h.split(':').map(Number);
      return heures * 60 + minutes;
    };
    const cibleMinutes = versMinutes(heure);
    candidats.sort(
      (a, b) =>
        Math.abs(cibleMinutes - versMinutes(a.heureDebut)) - Math.abs(cibleMinutes - versMinutes(b.heureDebut)),
    );
    return candidats[0].id;
  }
}