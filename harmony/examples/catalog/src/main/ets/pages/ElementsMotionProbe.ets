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
interface MotionInspectorTree { $type?: string; $ID?: number; $children?: MotionInspectorTree[]; content?: MotionInspectorTree; }
interface MotionFrameSample { elapsedMs: number; nodes: MotionNodeSample[]; }
interface MotionTouchSample { type: number; id: number; x: number; y: number; nativeTimestamp: number | undefined; sampledAtMs: number; sampledAtUptimeNs: number; }
interface MotionTrace { category: string; action: string; frames: MotionFrameSample[]; touches: MotionTouchSample[]; presentedActionElapsedMs?: number; }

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
  private targetPrefix: string;
  private traceFilename: string;
  private capturePopup: boolean;
  private popupSearchCount: number = 0;
  constructor(context: UIContext, targetPrefix: string = 'elements-motion-target-', traceFilename: string = 'elements-motion-trace.json', capturePopup: boolean = false) {
    this.context = context; this.targetPrefix = targetPrefix; this.traceFilename = traceFilename; this.capturePopup = capturePopup;
  }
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
    let popupId: number = -1;
    let presentedAction: (() => void) | undefined = afterPresentedMotion;
    const collect: () => void = (): void => {
      if (generation !== this.generation) { return; }
      const sample: MotionFrameSample = { elapsedMs: systemDateTime.getUptime(systemDateTime.TimeType.ACTIVE, false) - started, nodes: [] };
      const target: FrameNode | null = this.context.getFrameNodeById(this.targetPrefix + category);
      if (target !== null) {
        if (this.capturePopup && (category === 'date' || category === 'range')) {
          // FrameNode.getParent() stops at the page root; the native Popup is its window-level sibling.
          // Resolve only the real Popup Scroll ID from this UIContext's filtered inspector, then sample that node.
          let popup: FrameNode | null = popupId >= 0 ? this.context.getFrameNodeByUniqueId(popupId) : null;
          if (popup === null && popupId < 0) {
            this.popupSearchCount = 0;
            try {
              const tree: MotionInspectorTree = JSON.parse(this.context.getFilteredInspectorTree(['id'])) as MotionInspectorTree;
              const id: number = this.findInspectorPopupScroll(tree, 0, false);
              if (id >= 0) { popup = this.context.getFrameNodeByUniqueId(id); }
            } catch (_error) { /* A missing testing inspector leaves no sample; the native assertion will fail. */ }
          }
          if (popup !== null && popup.getNodeType() === 'Scroll') { popupId = popup.getUniqueId(); this.readNode(popup, 'popup', sample.nodes); }
        } else { this.readTree(target, 'target', sample.nodes, 0); }
      }
      // P1 circular waiting has its own stable target; the line subtree cannot prove its arc or period.
      if (this.capturePopup && category === 'progress') {
        const circular: FrameNode | null = this.context.getFrameNodeById('p1-progress-ring');
        if (circular !== null) { this.readTree(circular, 'circular', sample.nodes, 0); }
      }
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
        const shapes: MotionNodeSample[] = sample.nodes.filter((node: MotionNodeSample): boolean =>
          this.capturePopup ? (category === 'date' || category === 'range' ? node.type === 'Scroll' && node.opacity > 0 && node.opacity < 1 : node.type === 'Rect' || node.type === 'Path') : node.type === 'Shape' && node.path.startsWith('target'));
        if (shapes.length > 0) {
          presentedPositions.add(shapes.map((node: MotionNodeSample): string => String(node.id) + ':' + node.x + ':' + node.widthPx + (this.capturePopup ? ':' + node.opacity + ':' + JSON.stringify(node.paint) : '')).join('|'));
          if (presentedPositions.size >= 3) { const callback: () => void = presentedAction; presentedAction = undefined; trace.presentedActionElapsedMs = sample.elapsedMs; callback(); }
        }
      }
      if (sample.elapsedMs < 1800 && trace.frames.length < 120) { this.context.postFrameCallback(new ProbeFrame(collect)); }
      else { this.write(trace); if (this.currentTrace === trace) { this.currentTrace = undefined; } }
    };
    collect();
  }
  private readTree(node: FrameNode, path: string, output: MotionNodeSample[], depth: number): void {
    if (depth > (this.capturePopup ? 20 : 12) || output.length >= (this.capturePopup ? 600 : 240)) { return; }
    this.readNode(node, path, output);
    const count: number = Math.min(node.getChildrenCount(), 48);
    for (let index: number = 0; index < count; index++) {
      const child: FrameNode | null = node.getChild(index);
      if (child !== null) { this.readTree(child, path + '/' + index, output, depth + 1); }
    }
  }
  private findInspectorPopupScroll(node: MotionInspectorTree, depth: number, insidePopup: boolean): number {
    if (node === undefined || node === null || depth > 24 || this.popupSearchCount++ >= 600) { return -1; }
    const popup: boolean = insidePopup || node.$type === 'Popup';
    if (popup && node.$type === 'Scroll' && node.$ID !== undefined) {
      const id: number = Number(node.$ID); if (Number.isInteger(id) && id >= 0) { return id; }
    }
    if (node.content !== undefined) { const id: number = this.findInspectorPopupScroll(node.content, depth + 1, popup); if (id >= 0) { return id; } }
    const children: MotionInspectorTree[] = node.$children ?? [];
    for (let index: number = 0; index < Math.min(children.length, 48); index++) {
      const id: number = this.findInspectorPopupScroll(children[index], depth + 1, popup); if (id >= 0) { return id; }
    }
    return -1;
  }
  private readNode(node: FrameNode, path: string, output: MotionNodeSample[]): void {
    const position = node.getPositionToParentWithTransform();
    const size = node.getMeasuredSize();
    const type: string = node.getNodeType();
    let paint: MotionPaintSample | undefined = undefined;
    // Read only the small target subtree's paint channels, never TextInput attrs.
    // Popup Scroll already supplies actual opacity/transformed geometry; avoid serializing its inspector during timed motion.
    if (type === 'Button' || type === 'Rect' || type === 'Path' || type === 'Text' || type === 'Row' || type === 'Column' || type === 'Stack') {
      const inspector: MotionInspector = node.getInspectorInfo() as MotionInspector;
      const attrs: MotionPaintSample | undefined = inspector.$attrs;
      if (attrs !== undefined) { paint = { backgroundColor: attrs.backgroundColor, fontColor: attrs.fontColor, fontSize: attrs.fontSize, fontWeight: attrs.fontWeight,
        borderColor: attrs.borderColor, fill: attrs.fill, stroke: attrs.stroke, scale: attrs.scale, commands: attrs.commands }; }
    }
    output.push({ path: path, type: type, id: node.getUniqueId(), x: position.x, y: position.y,
      widthPx: size.width, heightPx: size.height, opacity: node.getOpacity(), paint: paint });
  }
  private write(trace: MotionTrace): void {
    const host = this.context.getHostContext();
    if (host === undefined) { return; }
    let file: fs.File | undefined = undefined;
    try {
      file = fs.openSync(host.cacheDir + '/' + this.traceFilename, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
      fs.writeSync(file.fd, JSON.stringify(trace));
    } catch (_error) {
      // A missing writable cache affects only optional catalog evidence.
    } finally { if (file !== undefined) { try { fs.closeSync(file); } catch (_error) {} } }
  }
}
