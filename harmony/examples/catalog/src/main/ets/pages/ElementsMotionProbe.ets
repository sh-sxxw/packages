import { FrameCallback, UIContext } from '@kit.ArkUI';
import { FrameNode } from '@ohos.arkui.node';
import fs from '@ohos.file.fs';
import systemDateTime from '@ohos.systemDateTime';

interface MotionNodeSample {
  path: string;
  type: string;
  id: number;
  x: number;
  y: number;
  widthPx: number;
  heightPx: number;
  opacity: number;
  paint: MotionPaintSample | undefined;
}
interface MotionPaintSample { backgroundColor?: string; fontColor?: string; fontSize?: string; fontWeight?: string; borderColor?: string; fill?: string; stroke?: string; scale?: string; commands?: string; }
interface MotionInspector { $attrs?: MotionPaintSample; }
interface MotionFrameSample { elapsedMs: number; nodes: MotionNodeSample[]; }
interface MotionTouchSample { type: number; id: number; x: number; y: number; nativeTimestamp: number | undefined; sampledAtMs: number; sampledAtUptimeNs: number; }
interface MotionTrace { category: string; action: string; frames: MotionFrameSample[]; touches: MotionTouchSample[]; }

class ProbeFrame extends FrameCallback {
  private action: () => void;
  constructor(action: () => void) { super(); this.action = action; }
  onFrame(_time: number): void { this.action(); }
}

/** Catalog-only, bounded native render-tree evidence. It never records input text. */
export class ElementsMotionProbe {
  private generation: number = 0;
  private context: UIContext;
  private currentTrace: MotionTrace | undefined = undefined;
  constructor(context: UIContext) { this.context = context; }
  stop(): void { this.generation++; this.currentTrace = undefined; }
  observeTouch(event: TouchEvent): void {
    const trace: MotionTrace | undefined = this.currentTrace;
    const point: TouchObject | undefined = event.changedTouches[0];
    if (trace === undefined || point === undefined || trace.touches.length >= 160) { return; }
    const timestamp: number = event.timestamp;
    trace.touches.push({ type: event.type, id: point.id, x: point.x, y: point.y,
      nativeTimestamp: Number.isFinite(timestamp) && timestamp >= 0 ? timestamp : undefined, sampledAtMs: Date.now(),
      sampledAtUptimeNs: systemDateTime.getUptime(systemDateTime.TimeType.ACTIVE, true) });
  }
  start(category: string, action: string, afterPresentedMotion?: () => void): void {
    this.stop();
    const generation: number = this.generation;
    const started: number = systemDateTime.getUptime(systemDateTime.TimeType.ACTIVE, false);
    const trace: MotionTrace = { category: category, action: action, frames: [], touches: [] }; this.currentTrace = trace;
    const presentedPositions: Set<string> = new Set<string>();
    let presentedAction: (() => void) | undefined = afterPresentedMotion;
    const collect: () => void = (): void => {
      if (generation !== this.generation) { return; }
      const sample: MotionFrameSample = { elapsedMs: systemDateTime.getUptime(systemDateTime.TimeType.ACTIVE, false) - started, nodes: [] };
      const target: FrameNode | null = this.context.getFrameNodeById('elements-motion-target-' + category);
      if (target !== null) { this.readTree(target, 'target', sample.nodes, 0); }
      const independent: FrameNode | null = this.context.getFrameNodeById('elements-motion-independent-skeleton');
      if (category === 'skeleton' && independent !== null) { this.readTree(independent, 'independent', sample.nodes, 0); }
      // The Sheet content is a host-owned builder rendered in a native cover.
      const sheet: FrameNode | null = this.context.getFrameNodeById(category === 'dialog' ? 'elements-dialog-motion-content' : 'elements-sheet-motion-content');
      if (sheet !== null) {
        let parent: FrameNode = sheet;
        for (let i: number = 0; i < 4; i++) { const next: FrameNode | null = parent.getParent(); if (next === null) { break; } parent = next; }
        this.readTree(parent, 'sheet', sample.nodes, 0);
      }
      trace.frames.push(sample);
      if (presentedAction !== undefined) {
        const shapes: MotionNodeSample[] = sample.nodes.filter((node: MotionNodeSample): boolean => node.type === 'Shape' && node.path.startsWith('target'));
        if (shapes.length > 0) {
          presentedPositions.add(shapes.map((node: MotionNodeSample): string => String(node.id) + ':' + node.x + ':' + node.widthPx).join('|'));
          if (presentedPositions.size >= 3) { const callback: () => void = presentedAction; presentedAction = undefined; callback(); }
        }
      }
      if (sample.elapsedMs < 1800 && trace.frames.length < 120) { this.context.postFrameCallback(new ProbeFrame(collect)); }
      else { this.write(trace); if (this.currentTrace === trace) { this.currentTrace = undefined; } }
    };
    collect();
  }
  private readTree(node: FrameNode, path: string, output: MotionNodeSample[], depth: number): void {
    if (depth > 12 || output.length >= 240) { return; }
    const position = node.getPositionToParentWithTransform();
    const size = node.getMeasuredSize();
    const type: string = node.getNodeType();
    let paint: MotionPaintSample | undefined = undefined;
    // Read only the small target subtree's paint channels, never TextInput attrs.
    if (type === 'Button' || type === 'Rect' || type === 'Path' || type === 'Text' || type === 'Row' || type === 'Column' || type === 'Stack') {
      const inspector: MotionInspector = node.getInspectorInfo() as MotionInspector;
      const attrs: MotionPaintSample | undefined = inspector.$attrs;
      if (attrs !== undefined) { paint = { backgroundColor: attrs.backgroundColor, fontColor: attrs.fontColor, fontSize: attrs.fontSize, fontWeight: attrs.fontWeight,
        borderColor: attrs.borderColor, fill: attrs.fill, stroke: attrs.stroke, scale: attrs.scale, commands: attrs.commands }; }
    }
    output.push({ path: path, type: type, id: node.getUniqueId(), x: position.x, y: position.y,
      widthPx: size.width, heightPx: size.height, opacity: node.getOpacity(), paint: paint });
    const count: number = Math.min(node.getChildrenCount(), 48);
    for (let index: number = 0; index < count; index++) {
      const child: FrameNode | null = node.getChild(index);
      if (child !== null) { this.readTree(child, path + '/' + index, output, depth + 1); }
    }
  }
  private write(trace: MotionTrace): void {
    const host = this.context.getHostContext();
    if (host === undefined) { return; }
    let file: fs.File | undefined = undefined;
    try {
      file = fs.openSync(host.cacheDir + '/elements-motion-trace.json', fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
      fs.writeSync(file.fd, JSON.stringify(trace));
    } catch (_error) {
      // A missing writable cache affects only optional catalog evidence.
    } finally { if (file !== undefined) { try { fs.closeSync(file); } catch (_error) {} } }
  }
}
