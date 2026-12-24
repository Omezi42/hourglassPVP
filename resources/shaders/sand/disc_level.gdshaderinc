// 日の中に下から溜まる砂の面(段位の昇格・戦績の勝率)。溜まりかけは中央が盛り、揺れながら上がる
// x は日の中心から半径を1とした位置、level は 0〜1。返すのは面の高さ(下が正)
float disc_top(float x, float level) {
	float swell = level * (1.0 - level) * 4.0;
	return 1.06 - 2.12 * level + swell * (0.16 * x * x - 0.08 + 0.03 * sin(x * 6.0 + level * 18.0));
}
