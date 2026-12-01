# SXXW Theme 画廊

仅使用 Flutter 原生 Material 控件消费 sxxw_theme，不实现 elements 或 route。提供原生控件、66 基础色、设计基础、112 组件角色四页；顶部选择 system/light/dark，调色板按钮切换固定宿主品牌覆盖，恢复按钮回到初始黑色模式。输入内容由宿主持有，切换主题时保留。原生对话框/底部面板用于检查主题继承。

从仓库根进入示例目录后运行：

```sh
cd flutter/examples/catalog
flutter pub get
flutter run
flutter analyze
flutter test
flutter build web
```

项目包含 Android、iOS、Web 工程。iOS 实机签名由宿主自行配置，仓库不写个人 development team。示例不使用持久化，仅当前进程保留主题偏好；刷新/重启回到初始状态。组件角色色块展示数据，不表示对应组件已经交付。

`sxxw_theme` 通过仓库内相对 path 依赖接入，无需克隆参考库或修改本机包路径。

示例声明 Material Icons 和 Flutter 模板中的 Cupertino Icons 字体，供平台原生/自适应控件使用；没有引入参考库字体或品牌资源。

实际执行结果由本次交付记录报告；Web 构建或浏览器截图不证明移动设备、输入法和读屏路径已通过。
