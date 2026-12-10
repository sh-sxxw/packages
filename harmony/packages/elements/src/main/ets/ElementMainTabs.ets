import { motionAfterFrame } from './ElementMotion';

/** A localized destination built by the host, identified independently of order. */
export class SxxwMainTab {
  readonly id: string;
  readonly title: string;
  readonly icon: ResourceStr | TabBarSymbol | undefined;

  constructor(id: string, title: string, icon?: ResourceStr | TabBarSymbol) {
    this.id = id;
    this.title = title;
    this.icon = icon;
  }
}

export enum SxxwNavigationBarStyle {
  Inline,
  Large
}

/** Apply this mode to an existing ArkUI Navigation via its titleMode modifier. */
export function sxxwNavigationTitleMode(style: SxxwNavigationBarStyle): NavigationTitleMode {
  return style === SxxwNavigationBarStyle.Large ? NavigationTitleMode.Free : NavigationTitleMode.Mini;
}

export interface SxxwMainTabContent {
  id: string;
}

/** Native Tabs owns page presentation. The host owns destinations and selection. */
@Component
export struct SxxwMainTabs {
  @Prop @Watch('scheduleUpdate') tabs: SxxwMainTab[] = [];
  @Prop @Watch('scheduleUpdate') value: string = '';
  @Prop isDisabled: boolean = false;
  onSelect: (tab: SxxwMainTab) => void = (_tab: SxxwMainTab): void => {};
  @BuilderParam content: ($$: SxxwMainTabContent) => void = this.emptyContent;

  @State private visibleTabs: SxxwMainTab[] = [];
  @State private selected: number = 0;
  private mounted: boolean = false;
  private updatePending: boolean = false;
  private updateEpoch: number = 0;

  aboutToAppear(): void {
    const index: number = this.validSelection();
    if (index < 0) { throw new Error('Main tabs require one to five distinct destinations with titles and an active ID'); }
    this.mounted = true;
    this.applyUpdate(index);
  }
  aboutToDisappear(): void { this.mounted = false; this.updatePending = false; this.updateEpoch++; }

  @Builder private emptyContent(_content: SxxwMainTabContent) { Column() {} }

  private scheduleUpdate(): void {
    if (!this.mounted || this.updatePending) { return; }
    this.updatePending = true;
    const epoch: number = ++this.updateEpoch;
    motionAfterFrame(this.getUIContext(), (): void => {
      if (!this.mounted || this.updateEpoch !== epoch) { return; }
      this.updatePending = false;
      const index: number = this.validSelection();
      if (index >= 0) { this.applyUpdate(index); }
    });
  }

  private validSelection(): number {
    if (this.tabs.length < 1 || this.tabs.length > 5) { return -1; }
    const ids: Set<string> = new Set<string>();
    for (const tab of this.tabs) {
      if (!tab.id.trim() || !tab.title.trim() || ids.has(tab.id)) { return -1; }
      ids.add(tab.id);
    }
    return this.tabs.findIndex((tab: SxxwMainTab): boolean => tab.id === this.value);
  }

  private applyUpdate(index: number): void {
    this.visibleTabs = this.tabs.slice();
    this.selected = index;
  }

  private tabBar(id: string): SubTabBarStyle | BottomTabBarStyle {
    const tab: SxxwMainTab | undefined = this.visibleTabs.find((item: SxxwMainTab): boolean => item.id === id);
    const title: string = tab?.title ?? '';
    return tab?.icon === undefined ? SubTabBarStyle.of(title) : BottomTabBarStyle.of(tab.icon, title);
  }

  private request(index: number): void {
    const tab: SxxwMainTab | undefined = this.visibleTabs[index];
    if (this.mounted && !this.updatePending && !this.isDisabled && tab !== undefined) { this.onSelect(tab); }
  }

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.selected }) {
      ForEach(this.visibleTabs, (tab: SxxwMainTab) => {
        TabContent() { this.content({ id: tab.id }) }.tabBar(this.tabBar(tab.id))
      }, (tab: SxxwMainTab): string => tab.id)
    }.scrollable(false)
      .onContentWillChange((current: number, proposed: number): boolean => {
        if (proposed === this.selected || proposed === current) { return true; }
        this.request(proposed);
        return false;
      })
      .onTabBarClick((index: number): void => { if (index === this.selected) { this.request(index); } })
  }
}
