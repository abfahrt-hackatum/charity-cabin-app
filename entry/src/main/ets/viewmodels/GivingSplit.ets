import { Allocation, Cause, MatchNgo } from '../models/Donor';

export function findMatches(selected: string[], causes: Cause[], orgs: MatchNgo[]): string[] {
  const grouped = causes.filter((cause: Cause) => selected.includes(cause.id))
    .map((cause: Cause) => orgs.filter((ngo: MatchNgo) => ngo.categoryId === cause.id));
  const matches: string[] = [];
  for (let round = 0; matches.length < 4 && grouped.some((list: MatchNgo[]) => list.length > round); round++) {
    for (const list of grouped) {
      if (list[round] && matches.length < 4) {
        matches.push(list[round].id);
      }
    }
  }
  for (const ngo of orgs) {
    if (matches.length >= 4) {
      break;
    }
    if (!matches.includes(ngo.id)) {
      matches.push(ngo.id);
    }
  }
  return matches;
}

export function equalSplit(ids: string[]): Allocation[] {
  return ids.map((id: string): Allocation => ({ ngoId: id, percent: 100 / ids.length }));
}

@ObservedV2
export class SplitEditor {
  @Trace values: Allocation[] = [];
  private held: string[] = [];

  private dragId: string = '';
  private dragStart: Allocation[] = [];

  reset(values: Allocation[]): void {
    this.values = values;
    this.held = [];
    this.dragId = '';
  }

  adjust(id: string, value: number, done: boolean): void {
    if (this.dragId !== id) {
      this.dragId = id;
      this.dragStart = this.values;
    }
    const next = this.dragStart.map((entry: Allocation): Allocation => ({ ngoId: entry.ngoId, percent: entry.percent }));
    const target = next.find((entry: Allocation) => entry.ngoId === id);
    if (!target || next.length <= 1) {
      return;
    }
    target.percent = Math.min(100, Math.max(0, value));
    let held = this.held.filter((key: string) => key !== id);
    let free = next.filter((entry: Allocation) => entry.ngoId !== id && !held.includes(entry.ngoId));
    if (free.length === 0) {
      free = next.filter((entry: Allocation) => entry.ngoId === held[0]);
      held = held.slice(1);
    }
    let remainder = 100 - target.percent;
    for (const key of held) {
      const entry = next.find((candidate: Allocation) => candidate.ngoId === key);
      if (entry) {
        remainder -= entry.percent;
      }
    }
    for (const entry of free) {
      entry.percent = Math.max(0, remainder) / free.length;
    }
    for (const key of held) {
      if (remainder >= 0) {
        break;
      }
      const entry = next.find((candidate: Allocation) => candidate.ngoId === key);
      if (entry) {
        const removed = Math.min(entry.percent, -remainder);
        entry.percent -= removed;
        remainder += removed;
      }
    }
    this.values = next;
    if (done) {
      this.held = [...this.held.filter((key: string) => key !== id), id];
      this.dragId = '';
    }
  }
}
