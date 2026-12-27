// Print the palettes of every Olo theme, light and dark, as JSON.
use olo_theme::{looks, ThemeMode};

fn main() {
    let mut out = Vec::new();
    for t in looks::THEMES {
        let light = looks::palette(t.id, ThemeMode::Light);
        let dark = looks::palette(t.id, ThemeMode::Dark);
        out.push(serde_json::json!({
            "id": t.id, "name": t.name, "about": t.about, "wallpaper": t.wallpaper,
            "light": light, "dark": dark,
        }));
    }
    println!("{}", serde_json::to_string_pretty(&out).unwrap());
}
