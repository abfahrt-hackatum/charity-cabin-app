# Cabin live wallpaper on Huawei phones

In Charity Cabin, open **Settings → Cabin wallpaper → Export live wallpaper for Themes**, then choose a file location. Export again after changing the room. The export captures the room loaded on the wallpaper page.

The ZIP contains the home-screen scene for a HarmonyOS 5+ Huawei Themes project. Inside the exported directory, `home/manifest.xml` defines a `Wallpaper` scene. Its sibling PNGs contain the room, furniture, Mochi and individual fireplace frames. The scene draws the layers in cabin order, fits the room to 84% of the virtual screen width and centers it vertically. Mochi hops in place and an owned fireplace animates using the original GIF delays. The animation ends after a short sequence to meet Huawei’s home-screen power rules. [Huawei Wallpaper scene](https://developer.huawei.com/consumer/cn/doc/content/themes-engine-next-home-0000002244819386/) · [Theme review requirements](https://developer.huawei.com/consumer/cn/doc/content/harmonyos5-theme-test-0000002318301165/)

## Apply through Huawei Themes

1. Extract the ZIP on the computer used to author the theme.
2. Open a compatible HarmonyOS phone project in Huawei Theme Studio Pro. Use the XML and its adjacent assets as the dynamic **Home** scene and assign `home-fallback.jpg` as the required 3120 × 3120 static fallback.
3. Preview the home scene with the target phone proportions. Use Huawei’s supported theme synchronization workflow for that project and target ROM, then select the synchronized home in Huawei Themes. Creator access and hardware support depend on the Huawei tools. [Theme Studio Pro](https://themestudio.cloud.huawei.com.cn/) · [Huawei theme design and device testing guidance](https://developer.huawei.com/consumer/cn/doc/content/themes-specification-next-0000002371431700/)

The ZIP is authoring source. The signed Charity Cabin application can export it, while Huawei’s system applications control the active home-screen wallpaper. Activation and launcher playback on the attached HarmonyOS 7 phone are pending. [Huawei wallpaper API](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-wallpaper/)
