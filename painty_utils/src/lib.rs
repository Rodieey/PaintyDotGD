use godot::{classes::Image, prelude::*};

struct PaintyUtilsExtension;

#[gdextension]
unsafe impl ExtensionLibrary for PaintyUtilsExtension {}

#[derive(GodotClass)]
#[class(base = Object)]
pub struct PaintyUtils {
    base: Base<Object>,
}

#[godot_api]
impl IObject for PaintyUtils {
    fn init(base: Base<Object>) -> Self {
        Self { base }
    }
}

#[godot_api]
impl PaintyUtils {
    #[func]
    fn get_bytemap_from_rect(rect: Rect2i, img_w: i32, img_h: i32) -> PackedByteArray {
        let w = img_w as usize;
        let h = img_h as usize;
        let mut bytes = vec![0u8; w * h * 4];

        let x_start = (rect.position.x.max(0)) as usize;
        let y_start = (rect.position.y.max(0)) as usize;
        let x_end = ((rect.position.x + rect.size.x).min(img_w)).max(0) as usize;
        let y_end = ((rect.position.y + rect.size.y).min(img_h)).max(0) as usize;

        for y in y_start..y_end {
            for x in x_start..x_end {
                let i = (y * w + x) * 4;
                bytes[i + 2] = 255;
                bytes[i + 3] = 102;
            }
        }

        PackedByteArray::from(bytes.as_slice())
    }

    #[func]
    fn get_bytemap_from_points(points: Array<Vector2i>, img_w: i32, img_h: i32) -> PackedByteArray {
        let w = img_w as usize;
        let h = img_h as usize;
        let n = points.len();

        let mut bitmap = vec![0u8; w * h];

        if n >= 3 {
            let pts: Vec<(i32, i32)> = (0..n)
                .map(|i| {
                    let p = points.at(i);
                    (p.x, p.y)
                })
                .collect();

            let y_min = pts.iter().map(|p| p.1).min().unwrap().max(0) as usize;
            let y_max = pts.iter().map(|p| p.1).max().unwrap().min(img_h - 1) as usize;

            for y in y_min..=y_max {
                let mut intersections: Vec<i32> = Vec::new();
                let y_i = y as i32;

                for i in 0..n {
                    let (ax, ay) = pts[i];
                    let (bx, by) = pts[(i + 1) % n];
                    if (ay <= y_i && by > y_i) || (by <= y_i && ay > y_i) {
                        let x = ax + (y_i - ay) * (bx - ax) / (by - ay);
                        intersections.push(x);
                    }
                }

                intersections.sort_unstable();

                let mut k = 0;
                while k + 1 < intersections.len() {
                    let x_start = intersections[k].max(0) as usize;
                    let x_end = intersections[k + 1].min(img_w - 1) as usize;

                    for x in x_start..=x_end {
                        bitmap[y * w + x] = 1;
                    }

                    k += 2;
                }
            }
        }

        PackedByteArray::from(bitmap.as_slice())
    }

    #[func]
    fn bytemap_to_rgba(bytemap: PackedByteArray) -> PackedByteArray {
        let src = bytemap.to_vec();
        let mut rgba = vec![0u8; src.len() * 4];
        for (i, &b) in src.iter().enumerate() {
            if b != 0 {
                let j = i * 4;
                rgba[j + 2] = 255;
                rgba[j + 3] = 102;
            }
        }
        PackedByteArray::from(rgba.as_slice())
    }

    #[func]
    fn get_erased_line_image_data(
        image_data: PackedByteArray,
        img_w: i32,
        img_h: i32,
        start_x: f32,
        start_y: f32,
        end_x: f32,
        end_y: f32,
        radius: i32,
        hardness: f32,
        selection_mask: PackedByteArray,
    ) -> PackedByteArray {
        let w = img_w as usize;
        let r = radius as f32;
        let hard_radius = hardness * r;
        let sigma = (r - hard_radius) / 3.0;

        let mut data = image_data.to_vec();

        let mask = selection_mask.as_slice();
        let has_selection = mask.iter().any(|&b| b != 0);

        let dx = end_x - start_x;
        let dy = end_y - start_y;
        let d = (dx * dx + dy * dy).sqrt();

        let step = (r * 0.25).max(0.5);
        let mut i = 0.0;

        loop {
            let lerp_fraction = if d == 0.0 { 1.0 } else { (i / d).min(1.0) };
            let cx = start_x + dx * lerp_fraction;
            let cy = start_y + dy * lerp_fraction;

            if cx + r < 0.0 || cx - r >= img_w as f32 || cy + r < 0.0 || cy - r >= img_h as f32 {
                if i >= d || d == 0.0 {
                    break;
                }
                i += step;
                continue;
            }

            let x_start = ((cx - r).floor() as i32).max(0) as usize;
            let x_end = ((cx + r).ceil() as i32).min(img_w - 1) as usize;
            let y_start = ((cy - r).floor() as i32).max(0) as usize;
            let y_end = ((cy + r).ceil() as i32).min(img_h - 1) as usize;

            for y in y_start..=y_end {
                for x in x_start..=x_end {
                    if has_selection && mask[y * w + x] == 0 {
                        continue;
                    }

                    let dist = (((x as f32 - cx) * (x as f32 - cx))
                        + ((y as f32 - cy) * (y as f32 - cy)))
                        .sqrt();

                    if dist > r {
                        continue;
                    }

                    let erase_alpha = if hardness >= 1.0 {
                        1.0f32
                    } else if dist <= hard_radius {
                        1.0f32
                    } else {
                        let diff = dist - hard_radius;
                        (-(diff * diff) / (2.0 * sigma * sigma)).exp()
                    };

                    let idx = (y * w + x) * 4;
                    if data[idx + 3] == 0 {
                        continue;
                    }

                    let cur_alpha = data[idx + 3] as f32 / 255.0;
                    let new_alpha = cur_alpha.min(1.0 - erase_alpha);
                    data[idx + 3] = (new_alpha * 255.0) as u8;
                }
            }

            if i >= d || d == 0.0 {
                break;
            }
            i += step;
        }

        PackedByteArray::from(data.as_slice())
    }
}

#[derive(GodotClass)]
#[class(base = Object)]
pub struct SelectionMap {
    base: Base<Object>,
    width: usize,
    height: usize,
    bytes: Vec<u8>,
}

#[godot_api]
impl IObject for SelectionMap {
    fn init(base: Base<Object>) -> Self {
        Self {
            base,
            width: 0,
            height: 0,
            bytes: Vec::new(),
        }
    }
}

#[godot_api]
impl SelectionMap {
    #[func]
    fn create(&mut self, width: i32, height: i32) {
        self.width = width as usize;
        self.height = height as usize;
        self.bytes = vec![0u8; self.width * self.height];
    }

    #[func]
    fn get_bit(&self, x: i32, y: i32) -> bool {
        let x = x as usize;
        let y = y as usize;
        if x >= self.width || y >= self.height {
            return false;
        }
        self.bytes[y * self.width + x] != 0
    }

    #[func]
    fn set_rect(&mut self, rect: Rect2i, value: bool) {
        let v = if value { 1u8 } else { 0u8 };
        let x_start = (rect.position.x.max(0)) as usize;
        let y_start = (rect.position.y.max(0)) as usize;
        let x_end = ((rect.position.x + rect.size.x) as usize).min(self.width);
        let y_end = ((rect.position.y + rect.size.y) as usize).min(self.height);
        for y in y_start..y_end {
            let row_start = y * self.width + x_start;
            let row_end = y * self.width + x_end;
            self.bytes[row_start..row_end].fill(v);
        }
    }

    #[func]
    fn merge_bytemap(&mut self, overlay: PackedByteArray) {
        let ov = overlay.to_vec();
        for i in 0..self.bytes.len().min(ov.len()) {
            if ov[i] != 0 {
                self.bytes[i] = 1;
            }
        }
    }

    #[func]
    fn offset_map(&mut self, offset: Vector2i) {
        let w = self.width as i32;
        let h = self.height as i32;
        let mut new_bytes = vec![0u8; self.bytes.len()];
        for y in 0..h {
            for x in 0..w {
                let src_x = x - offset.x;
                let src_y = y - offset.y;
                if src_x >= 0 && src_x < w && src_y >= 0 && src_y < h {
                    new_bytes[(y * w + x) as usize] = self.bytes[(src_y * w + src_x) as usize];
                }
            }
        }
        self.bytes = new_bytes;
    }

    #[func]
    fn subtract_bytemap(&mut self, overlay: PackedByteArray) {
        let ov = overlay.to_vec();
        for i in 0..self.bytes.len().min(ov.len()) {
            if ov[i] != 0 {
                self.bytes[i] = 0;
            }
        }
    }

    #[func]
    fn has_any(&self) -> bool {
        self.bytes.iter().any(|&b| b != 0)
    }

    #[func]
    fn clear(&mut self) {
        self.bytes.fill(0);
    }

    #[func]
    fn to_texture_bytes(&self) -> PackedByteArray {
        let mut rgba = vec![0u8; self.bytes.len() * 4];
        for (i, &b) in self.bytes.iter().enumerate() {
            if b != 0 {
                let j = i * 4;
                rgba[j + 2] = 255;
                rgba[j + 3] = 102;
            }
        }
        PackedByteArray::from(rgba.as_slice())
    }

    #[func]
    fn get_bytes(&self) -> PackedByteArray {
        PackedByteArray::from(self.bytes.as_slice())
    }

    #[func]
    fn lift_to_floating(&self, mut current_image: Gd<Image>, mut floating_image: Gd<Image>) {
        let mut current_data = current_image.get_data().to_vec();
        let mut floating_data = floating_image.get_data().to_vec();

        for i in 0..self.bytes.len() {
            if self.bytes[i] != 0 {
                let px = i * 4;
                floating_data[px] = current_data[px];
                floating_data[px + 1] = current_data[px + 1];
                floating_data[px + 2] = current_data[px + 2];
                floating_data[px + 3] = current_data[px + 3];
                current_data[px] = 0;
                current_data[px + 1] = 0;
                current_data[px + 2] = 0;
                current_data[px + 3] = 0;
            }
        }

        let w = self.width as i32;
        let h = self.height as i32;
        current_image.set_data(
            w,
            h,
            false,
            godot::classes::image::Format::RGBA8,
            &PackedByteArray::from(current_data.as_slice()),
        );
        floating_image.set_data(
            w,
            h,
            false,
            godot::classes::image::Format::RGBA8,
            &PackedByteArray::from(floating_data.as_slice()),
        );
    }
}
