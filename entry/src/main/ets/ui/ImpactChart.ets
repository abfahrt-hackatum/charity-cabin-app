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

function niceMax(value: number): number {
  const magnitude = Math.pow(10, Math.floor(Math.log10(value)));
  const steps: number[] = [1, 2, 2.5, 5, 10];
  for (const step of steps) {
    if (step * magnitude >= value) {
      return step * magnitude;
    }
  }
  return 10 * magnitude;
}

@ComponentV2
export struct ImpactChart {
  @Require @Param history: History[];
  @Require @Param orgs: ImpactNgo[];
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private euroShort(cents: number): string {
    const value = cents / 100;
    if (value >= 1000000) {
      return '€' + Math.round(value / 100000) / 10 + 'M';
    }
    if (value >= 1000) {
      const thousands = Math.round(value / 1000);
      return thousands >= 1000 ? '€1M' : '€' + thousands + 'K';
    }
    return euros(cents);
  }

  private monthLabel(date: string): string {
    try {
      return new Date(date).toLocaleDateString('en-GB', { month: 'short' });
    } catch (_) {
      return '';
    }
  }

  private lastValue(values: number[]): number {
    return values.length > 0 ? values[values.length - 1] : 0;
  }

  private dot(x: number, y: number, color: string): void {
    this.ctx.beginPath();
    this.ctx.arc(x, y, 4.5, 0, Math.PI * 2);
    this.ctx.fillStyle = color;
    this.ctx.fill();
    this.ctx.lineWidth = 2;
    this.ctx.strokeStyle = Theme.paper;
    this.ctx.stroke();
  }

  private draw(): void {
    const width = this.ctx.width;
    const height = this.ctx.height;
    if (width <= 0 || height <= 0 || this.history.length === 0) {
      return;
    }
    this.ctx.clearRect(0, 0, width, height);
    const count = this.history.length + 1;
    const left = 40;
    const right = width - 8;
    const top = 10;
    const bottom = height - 22;
    const showSum = this.orgs.length > 1;
    const totalValues = cumulative(this.history);
    const lines: PlotLine[] = this.orgs.map((org: ImpactNgo): PlotLine => ({
      color: org.color, values: cumulative(this.history, org.id)
    }));
    let peak = 1;
    for (const line of lines) {
      for (const value of line.values) {
        peak = Math.max(peak, value);
      }
    }
    if (showSum) {
      for (const value of totalValues) {
        peak = Math.max(peak, value);
      }
    }
    const max = niceMax(peak);
    const x = (index: number): number =>
      left + (count <= 1 ? 0 : (index / (count - 1)) * (right - left));
    const y = (value: number): number => top + (1 - value / max) * (bottom - top);

    this.ctx.font = 'bold 10vp sans-serif';
    this.ctx.textBaseline = 'middle';
    this.ctx.textAlign = 'right';
    this.ctx.fillStyle = Theme.muted;
    for (const tick of [0, max / 2, max]) {
      this.ctx.strokeStyle = Theme.border;
      this.ctx.lineWidth = 1;
      this.ctx.setLineDash(tick > 0 ? [3, 4] : []);
      this.ctx.beginPath();
      this.ctx.moveTo(left, y(tick));
      this.ctx.lineTo(right, y(tick));
      this.ctx.stroke();
      this.ctx.fillText(this.euroShort(tick), left - 6, y(tick));
    }
    this.ctx.setLineDash([]);

    const labels: string[] = ['Start'];
    for (const row of this.history) {
      labels.push(this.monthLabel(row.date));
    }
    const step = Math.max(1, Math.ceil((count - 1) / 4));
    this.ctx.textBaseline = 'middle';
    for (let index = 0; index < count; index++) {
      const show = index === 0 || index === count - 1 ||
        (index % step === 0 && count - 1 - index >= step / 2);
      if (!show) {
        continue;
      }
      this.ctx.textAlign = index === 0 ? 'left' : (index === count - 1 ? 'right' : 'center');
      this.ctx.fillText(labels[index], x(index), height - 8);
    }

    this.ctx.lineWidth = 2.5;
    this.ctx.lineJoin = 'round';
    this.ctx.lineCap = 'round';
    for (const line of lines) {
      this.ctx.beginPath();
      this.ctx.strokeStyle = line.color;
      this.ctx.moveTo(x(0), y(line.values[0]));
      for (let index = 1; index < line.values.length; index++) {
        this.ctx.lineTo(x(index), y(line.values[index]));
      }
      this.ctx.stroke();
      this.dot(x(count - 1), y(line.values[count - 1]), line.color);
    }
    if (showSum) {
      this.ctx.beginPath();
      this.ctx.strokeStyle = Theme.cocoa;
      this.ctx.lineWidth = 2;
      this.ctx.setLineDash([5, 4]);
      this.ctx.moveTo(x(0), y(totalValues[0]));
      for (let index = 1; index < totalValues.length; index++) {
        this.ctx.lineTo(x(index), y(totalValues[index]));
      }
      this.ctx.stroke();
      this.ctx.setLineDash([]);
      this.dot(x(count - 1), y(totalValues[count - 1]), Theme.cocoa);
    }
  }

  @Builder
  legendRow(label: string, color: string, cents: number) {
    Row({ space: 6 }) {
      Circle({ width: 10, height: 10 }).fill(color)
      Text(label).fontFamily(Theme.boldFont).fontSize(12).fontColor(Theme.cocoa)
      Text(this.euroShort(cents)).fontFamily(Theme.bodyFont).fontSize(12).fontColor(Theme.muted)
    }.margin({ right: 18, bottom: 4 })
  }

  build() {
    Column({ space: 8 }) {
      Text('Total given per organisation')
        .fontFamily(Theme.boldFont).fontSize(14).fontColor(Theme.cocoa)
      Canvas(this.ctx)
        .width('100%').height(150).onReady(() => this.draw()).onAreaChange(() => this.draw())
        .accessibilityText('Cumulative giving per organisation over time')
      if (this.orgs.length > 1) {
        Row({ space: 6 }) {
          Row({ space: 2 }) {
            Row().width(5).height(2).backgroundColor(Theme.cocoa)
            Row().width(5).height(2).backgroundColor(Theme.cocoa)
          }
          Text('All together').fontFamily(Theme.boldFont).fontSize(12).fontColor(Theme.cocoa)
          Text(this.euroShort(this.lastValue(cumulative(this.history))))
            .fontFamily(Theme.bodyFont).fontSize(12).fontColor(Theme.muted)
        }.width('100%').margin({ bottom: 4 })
      }
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.orgs, (org: ImpactNgo) => {
          this.legendRow(org.shortName, org.color,
            this.lastValue(cumulative(this.history, org.id)))
        }, (org: ImpactNgo) => 'chart-legend-' + org.id)
      }.width('100%')
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
}
