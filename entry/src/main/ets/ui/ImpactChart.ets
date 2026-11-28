import { History, HistoryPart, ImpactNgo } from '../models/Donor';
import { euros, Theme } from './Theme';

interface PlotLine {
  color: string;
  values: number[];
}

function cumulative(rows: History[], ngoId?: string): number[] {
  let sum = 0;
  return [0, ...rows.map((row: History) => {
    sum += row.parts.filter((part: HistoryPart) => !ngoId || part.ngoId === ngoId)
      .reduce((total: number, part: HistoryPart) => total + part.cents, 0);
    return sum;
  })];
}

@ComponentV2
export struct ImpactChart {
  @Require @Param history: History[];
  @Require @Param orgs: ImpactNgo[];
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  @Local private showTotals: boolean = false;

  private draw(): void {
    const width = this.ctx.width;
    const height = this.ctx.height;
    if (width <= 0 || height <= 0 || this.history.length === 0) {
      return;
    }
    this.ctx.clearRect(0, 0, width, height);
    const total = cumulative(this.history);
    const max = Math.max(1, total[total.length - 1]);
    const top = 12;
    const bottom = height - 14;
    const left = 64;
    const right = width - 12;
    const mid = (top + bottom) / 2;
    this.ctx.fillStyle = Theme.muted;
    this.ctx.font = '12vp sans-serif';
    this.ctx.textAlign = 'left';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText(euros(max), 2, top);
    this.ctx.fillText(euros(Math.round(max / 2)), 2, mid);
    this.ctx.fillText('€0', 2, bottom);
    this.ctx.strokeStyle = Theme.border;
    this.ctx.lineWidth = 1;
    for (const y of [top, mid, bottom]) {
      this.ctx.beginPath();
      this.ctx.moveTo(left, y);
      this.ctx.lineTo(right, y);
      this.ctx.stroke();
    }
    const lines: PlotLine[] = this.orgs.map((org: ImpactNgo): PlotLine => ({
      color: org.color, values: cumulative(this.history, org.id)
    }));
    lines.push({ color: Theme.cocoa, values: total });
    for (const line of lines) {
      this.ctx.beginPath();
      this.ctx.strokeStyle = line.color;
      this.ctx.lineWidth = 2;
      this.ctx.moveTo(left, bottom);
      for (let index = 1; index < line.values.length; index++) {
        const x = left + ((right - left) * index / this.history.length);
        const y = bottom - ((bottom - top) * line.values[index] / max);
        this.ctx.lineTo(x, y);
      }
      this.ctx.stroke();
    }
  }

  private monthTotal(row: History): string {
    return euros(row.parts.reduce((total: number, part: HistoryPart) => total + part.cents, 0));
  }

  @Builder
  legend(label: string, color: string) {
    Row({ space: 5 }) {
      Circle({ width: 8, height: 8 }).fill(color)
      Text(label).fontFamily(Theme.bodyFont).fontSize(13).fontColor(Theme.cocoa)
    }.margin({ right: 12, bottom: 4 })
  }

  build() {
    Column({ space: 9 }) {
      Text('Total given over time').fontFamily(Theme.boldFont).fontSize(15).fontColor(Theme.cocoa)
      Canvas(this.ctx)
        .width('100%').height(138).onReady(() => this.draw()).onAreaChange(() => this.draw())
        .accessibilityText('Cumulative giving chart. Open monthly totals for exact figures.')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.legend('All together', Theme.cocoa)
        ForEach(this.orgs, (org: ImpactNgo) => {
          this.legend(org.shortName, org.color)
        }, (org: ImpactNgo) => org.id)
      }.width('100%')
      Button(this.showTotals ? 'Hide monthly totals' : 'Show monthly totals')
        .height(44).fontFamily(Theme.boldFont).fontColor(Theme.clay).backgroundColor(Color.Transparent)
        .onClick(() => { this.showTotals = !this.showTotals; })
      if (this.showTotals) {
        ForEach(this.history, (row: History) => {
          Row({ space: 8 }) {
            Text(new Date(row.date).toLocaleDateString()).layoutWeight(1)
              .fontFamily(Theme.bodyFont).fontSize(14).fontColor(Theme.muted)
            Text(this.monthTotal(row)).fontFamily(Theme.boldFont).fontSize(15).fontColor(Theme.cocoa)
          }.width('100%')
        }, (row: History) => String(row.month))
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
}
