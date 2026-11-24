import os
import math
import subprocess
from PIL import Image, ImageDraw, ImageFont

# Canvas dimensions
W, H = 1080, 1080
FPS = 24
TOTAL_SECONDS = 9.5
TOTAL_FRAMES = int(FPS * TOTAL_SECONDS)

OUT_DIR = "tmp/video_test/frames"
os.makedirs(OUT_DIR, exist_ok=True)
VIDEO_OUT = "tmp/video_test/cartoon_izah_sessiz.mp4"

# Fonts
FONT_HEADING = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 38)
FONT_SUB = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 24)
FONT_QUESTION = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 34)
FONT_OPTION = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 28)
FONT_BUBBLE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 26)
FONT_BADGE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 22)
FONT_ICON = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 36)

# Colors
BG_GRAD_TOP = (240, 245, 255)
BG_GRAD_BOT = (220, 235, 252)
PRIMARY = (79, 70, 229)       # Indigo
CARD_BG = (255, 255, 255)
CARD_BORDER = (226, 232, 240)
TEXT_DARK = (15, 23, 42)
TEXT_MUTED = (100, 116, 139)
CORRECT_GREEN = (16, 185, 129)
WRONG_RED = (239, 68, 68)
GOLD = (245, 158, 11)

def ease_out_back(t):
    c1 = 1.70158
    c3 = c1 + 1
    return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2)

def ease_out_cubic(t):
    return 1 - math.pow(1 - t, 3)

def clamp(v, min_v, max_v):
    return max(min_v, min(v, max_v))

def draw_mascot(draw, cx, cy, scale, blink, wing_up=False, winking=False, happy=False):
    """Draws a cute cartoon owl mascot with graduation cap."""
    r_body = 90 * scale
    
    # Body shadow
    draw.ellipse([
        (cx - r_body * 0.9, cy + r_body * 0.8),
        (cx + r_body * 0.9, cy + r_body * 1.1)
    ], fill=(200, 210, 225, 150))
    
    # Feet
    foot_col = (245, 158, 11)
    for fx in [cx - 35 * scale, cx + 35 * scale]:
        draw.ellipse([(fx - 18 * scale, cy + r_body * 0.85), (fx + 18 * scale, cy + r_body * 1.05)], fill=foot_col)
    
    # Body (Warm amber/golden plumage)
    draw.ellipse([
        (cx - r_body, cy - r_body),
        (cx + r_body, cy + r_body)
    ], fill=(245, 166, 35))
    
    # Belly (soft cream)
    draw.ellipse([
        (cx - r_body * 0.65, cy - r_body * 0.1),
        (cx + r_body * 0.65, cy + r_body * 0.88)
    ], fill=(254, 243, 199))
    
    # Cheeks (Cute pink blush)
    blush_col = (251, 146, 60)
    draw.ellipse([(cx - 70 * scale, cy + 10 * scale), (cx - 40 * scale, cy + 30 * scale)], fill=blush_col)
    draw.ellipse([(cx + 40 * scale, cy + 10 * scale), (cx + 70 * scale, cy + 30 * scale)], fill=blush_col)

    # Eyes
    eye_r = 30 * scale
    for is_right, ex in enumerate([cx - 40 * scale, cx + 40 * scale]):
        if is_right and winking:
            # Wink curved arc
            draw.arc([(ex - eye_r, cy - 20 * scale), (ex + eye_r, cy + 10 * scale)], start=0, end=180, fill=(30, 41, 59), width=int(6 * scale))
        else:
            eh = eye_r * (1.0 - blink * 0.85)
            # White eye
            draw.ellipse([(ex - eye_r, cy - eh), (ex + eye_r, cy + eh)], fill=(255, 255, 255), outline=(30, 41, 59), width=int(3 * scale))
            if blink < 0.7:
                # Pupil
                pr = 15 * scale
                py = cy
                px = ex + (4 * scale if wing_up else 0)
                draw.ellipse([(px - pr, py - pr * (1 - blink)), (px + pr, py + pr * (1 - blink))], fill=(30, 41, 59))
                # Catchlight
                draw.ellipse([(px - pr * 0.5, py - pr * 0.6), (px, py - pr * 0.1)], fill=(255, 255, 255))
    
    # Beak
    draw.polygon([
        (cx - 14 * scale, cy - 2 * scale),
        (cx + 14 * scale, cy - 2 * scale),
        (cx, cy + 18 * scale)
    ], fill=(234, 88, 12))
    
    # Wings
    if wing_up:
        # Right wing pointing up/left
        draw.polygon([
            (cx + r_body * 0.8, cy),
            (cx + r_body * 1.5, cy - 60 * scale),
            (cx + r_body * 0.9, cy + 50 * scale)
        ], fill=(217, 119, 6))
        # Left wing resting
        draw.polygon([
            (cx - r_body * 0.8, cy),
            (cx - r_body * 1.2, cy + 30 * scale),
            (cx - r_body * 0.7, cy + 50 * scale)
        ], fill=(217, 119, 6))
    else:
        # Both resting
        draw.polygon([
            (cx - r_body * 0.8, cy),
            (cx - r_body * 1.25, cy + 35 * scale),
            (cx - r_body * 0.7, cy + 55 * scale)
        ], fill=(217, 119, 6))
        draw.polygon([
            (cx + r_body * 0.8, cy),
            (cx + r_body * 1.25, cy + 35 * scale),
            (cx + r_body * 0.7, cy + 55 * scale)
        ], fill=(217, 119, 6))

    # Graduation Cap
    cap_cx = cx
    cap_cy = cy - r_body * 0.95
    cap_w = 110 * scale
    cap_h = 42 * scale
    draw.polygon([
        (cap_cx, cap_cy - cap_h),
        (cap_cx + cap_w, cap_cy),
        (cap_cx, cap_cy + cap_h),
        (cap_cx - cap_w, cap_cy)
    ], fill=(30, 41, 59))
    # Cap skull band
    draw.rectangle([
        (cap_cx - 45 * scale, cap_cy),
        (cap_cx + 45 * scale, cap_cy + 22 * scale)
    ], fill=(15, 23, 42))
    # Golden Tassel
    draw.line([(cap_cx, cap_cy), (cap_cx + cap_w * 0.7, cap_cy + 30 * scale)], fill=(245, 158, 11), width=int(4 * scale))
    draw.ellipse([(cap_cx + cap_w * 0.7 - 6 * scale, cap_cy + 28 * scale), (cap_cx + cap_w * 0.7 + 6 * scale, cap_cy + 42 * scale)], fill=(245, 158, 11))

def draw_speech_bubble(draw, x, y, w, h, text, tail_pos="bottom"):
    """Draws a cute dialogue bubble with text."""
    draw.rounded_rectangle([(x, y), (x + w, y + h)], radius=24, fill=(255, 255, 255), outline=(79, 70, 229), width=3)
    # Tail
    if tail_pos == "right":
        draw.polygon([(x + w - 4, y + h * 0.6), (x + w + 24, y + h * 0.75), (x + w - 4, y + h * 0.85)], fill=(255, 255, 255))
        draw.line([(x + w - 4, y + h * 0.6), (x + w + 24, y + h * 0.75)], fill=(79, 70, 229), width=3)
        draw.line([(x + w + 24, y + h * 0.75), (x + w - 4, y + h * 0.85)], fill=(79, 70, 229), width=3)
    elif tail_pos == "bottom":
        draw.polygon([(x + w * 0.45, y + h - 2), (x + w * 0.5, y + h + 20), (x + w * 0.6, y + h - 2)], fill=(255, 255, 255))
        draw.line([(x + w * 0.45, y + h - 2), (x + w * 0.5, y + h + 20)], fill=(79, 70, 229), width=3)
        draw.line([(x + w * 0.5, y + h + 20), (x + w * 0.6, y + h - 2)], fill=(79, 70, 229), width=3)
    
    # Text
    lines = text.split("\n")
    total_text_h = len(lines) * 32
    start_y = y + (h - total_text_h) / 2
    for i, line in enumerate(lines):
        draw.text((x + w / 2, start_y + i * 32), line, font=FONT_BUBBLE, fill=TEXT_DARK, anchor="mm")

def draw_stars(draw, cx, cy, count, radius, phase):
    """Draws rotating cartoon celebration stars."""
    for i in range(count):
        angle = (2 * math.pi / count) * i + phase
        r = radius + 15 * math.sin(phase * 3 + i)
        sx = cx + r * math.cos(angle)
        sy = cy + r * math.sin(angle)
        star_size = 14 + 6 * math.sin(phase * 4 + i)
        # 4-point cartoon star
        draw.polygon([
            (sx, sy - star_size),
            (sx + star_size * 0.35, sy - star_size * 0.35),
            (sx + star_size, sy),
            (sx + star_size * 0.35, sy + star_size * 0.35),
            (sx, sy + star_size),
            (sx - star_size * 0.35, sy + star_size * 0.35),
            (sx - star_size, sy),
            (sx - star_size * 0.35, sy - star_size * 0.35),
        ], fill=(251, 191, 36))

print("Rendering video frames...")
for f in range(TOTAL_FRAMES):
    t_sec = f / FPS
    
    # Base background gradient
    img = Image.new('RGB', (W, H), (245, 247, 252))
    draw = ImageDraw.Draw(img)
    
    # Subtle background pattern dots
    for gx in range(40, W, 80):
        for gy in range(40, H, 80):
            draw.ellipse([(gx - 3, gy - 3), (gx + 3, gy + 3)], fill=(226, 232, 240))
            
    # 1. Header Banner
    draw.rounded_rectangle([(50, 30), (W - 50, 115)], radius=24, fill=(30, 41, 59))
    draw.text((80, 72), "🎓 HAZIROL", font=FONT_HEADING, fill=(255, 255, 255), anchor="lm")
    draw.rounded_rectangle([(W - 310, 50), (W - 80, 95)], radius=15, fill=(79, 70, 229))
    draw.text((W - 195, 72), "VİDEOLU İZAH", font=FONT_SUB, fill=(255, 255, 255), anchor="mm")
    
    # 2. Question Card
    # Entrance animation 0s - 1.2s
    q_progress = clamp(t_sec / 1.0, 0, 1)
    q_scale = ease_out_back(q_progress)
    q_top = 145
    q_height = 145
    
    draw.rounded_rectangle([(50, q_top), (W - 50, q_top + q_height)], radius=26, fill=(255, 255, 255), outline=CARD_BORDER, width=2)
    # Question tag
    draw.rounded_rectangle([(80, q_top + 18), (340, q_top + 52)], radius=10, fill=(238, 242, 255))
    draw.text((210, q_top + 35), "İNFORMATİKA • QURĞULAR", font=FONT_BADGE, fill=(79, 70, 229), anchor="mm")
    # Question text
    draw.text((80, q_top + 95), "Hansı qurğu kompüterə məlumatı DAXİL edir?", font=FONT_QUESTION, fill=TEXT_DARK, anchor="lm")

    # Options data: (Label, Title, Subtitle, isCorrect, eliminatedAtSec)
    options = [
        ("A", "Monitor", "Təsviri ekranda göstərir (xaricetmə)", False, 2.8),
        ("B", "Printer", "Kağıza çap edir (xaricetmə)", False, 4.4),
        ("C", "Skaner", "Kağızdakı məlumatı kompüterə ötürür", True, None),
        ("D", "Dinamik", "Səsi eşidilməsi üçün xaric edir", False, 5.8)
    ]
    
    # Draw Options (Starting from y=320)
    opt_y_start = 315
    opt_h = 95
    opt_gap = 18
    
    for idx, (label, title, sub, is_corr, elim_time) in enumerate(options):
        oy = opt_y_start + idx * (opt_h + opt_gap)
        
        # State logic based on time
        is_eliminated = elim_time is not None and t_sec >= elim_time
        is_correct_highlight = is_corr and t_sec >= 6.8
        
        # Box styling
        if is_correct_highlight:
            # Pulsing green card
            pulse = math.sin((t_sec - 6.8) * 8) * 4
            draw.rounded_rectangle([(45 - pulse, oy - pulse), (W - 45 + pulse, oy + opt_h + pulse)], radius=24, fill=(236, 253, 245), outline=CORRECT_GREEN, width=4)
            badge_bg = CORRECT_GREEN
            badge_fg = (255, 255, 255)
            t_col = (6, 95, 70)
        elif is_eliminated:
            draw.rounded_rectangle([(50, oy), (W - 50, oy + opt_h)], radius=22, fill=(248, 250, 252), outline=(226, 232, 240), width=2)
            badge_bg = (241, 245, 249)
            badge_fg = TEXT_MUTED
            t_col = TEXT_MUTED
        else:
            draw.rounded_rectangle([(50, oy), (W - 50, oy + opt_h)], radius=22, fill=(255, 255, 255), outline=CARD_BORDER, width=2)
            badge_bg = (238, 242, 255)
            badge_fg = PRIMARY
            t_col = TEXT_DARK
            
        # Option Badge circle (A, B, C, D)
        bcx = 100
        bcy = oy + opt_h / 2
        draw.ellipse([(bcx - 26, bcy - 26), (bcx + 26, bcy + 26)], fill=badge_bg)
        draw.text((bcx, bcy), label, font=FONT_OPTION, fill=badge_fg, anchor="mm")
        
        # Title and sub
        draw.text((150, oy + 32), title, font=FONT_OPTION, fill=t_col, anchor="lm")
        draw.text((150, oy + 68), sub, font=FONT_SUB, fill=TEXT_MUTED if not is_correct_highlight else (4, 120, 87), anchor="lm")
        
        # Status icon on the right
        if is_correct_highlight:
            # Checkmark badge
            draw.rounded_rectangle([(W - 220, oy + 22), (W - 80, oy + opt_h - 22)], radius=16, fill=CORRECT_GREEN)
            draw.text((W - 150, oy + opt_h / 2), "DÜZGÜNDÜR", font=FONT_BADGE, fill=(255, 255, 255), anchor="mm")
        elif is_eliminated:
            # Red cross
            cx_icon = W - 110
            cy_icon = oy + opt_h / 2
            draw.line([(cx_icon - 16, cy_icon - 16), (cx_icon + 16, cy_icon + 16)], fill=WRONG_RED, width=5)
            draw.line([(cx_icon + 16, cy_icon - 16), (cx_icon - 16, cy_icon + 16)], fill=WRONG_RED, width=5)

    # 3. Mascot & Speech Bubble area (bottom 770 to 1050)
    # Mascot animation
    mascot_x = W - 180
    mascot_bounce = math.sin(t_sec * 5) * 8
    mascot_y = 910 + mascot_bounce
    
    # Blinking logic (blinks every 2.5 seconds)
    blink_cycle = (t_sec % 2.5)
    blink = 1.0 if (2.3 < blink_cycle < 2.45) else 0.0
    
    wing_pointing = (2.2 <= t_sec <= 3.8) or (4.0 <= t_sec <= 5.2) or (t_sec >= 6.8)
    happy_mode = t_sec >= 6.8
    winking = (8.2 <= t_sec <= 9.2)
    
    draw_mascot(draw, mascot_x, mascot_y, scale=1.0, blink=blink, wing_up=wing_pointing, winking=winking, happy=happy_mode)
    
    # Speech bubble dynamic text
    if t_sec < 2.5:
        bubble_text = "Gəl variantları bir-bir\naraşdıraq! 🧐"
    elif t_sec < 4.2:
        bubble_text = "Monitor təsviri göstərir,\nməlumat daxil etmir! ❌"
    elif t_sec < 5.6:
        bubble_text = "Printer kağıza çıxarışdır,\nyəni xaricetmədir! ❌"
    elif t_sec < 6.8:
        bubble_text = "Dinamik səsi xaric edir,\nbura uyğun deyil! ❌"
    else:
        bubble_text = "Afərin! Skaner sənədi oxuyub\nkompüterə DAXİL edir! 🚀"
        
    draw_speech_bubble(draw, 60, 785, 590, 115, bubble_text, tail_pos="right")
    
    # Celebration stars on final success
    if t_sec >= 6.8:
        draw_stars(draw, W - 180, mascot_y - 120, count=6, radius=65, phase=(t_sec - 6.8) * 3)
        # Success Bottom Banner
        draw.rounded_rectangle([(60, 925), (650, 1025)], radius=20, fill=(16, 185, 129))
        draw.text((355, 960), "✅ Düzgün cavab: C) Skaner", font=FONT_OPTION, fill=(255, 255, 255), anchor="mm")
        draw.text((355, 995), "Hazırol ilə sınaqlara hazırlaş!", font=FONT_BADGE, fill=(209, 250, 229), anchor="mm")
        
    frame_path = os.path.join(OUT_DIR, f"frame_{f:04d}.png")
    img.save(frame_path)

print(f"Generated {TOTAL_FRAMES} frames. Compiling with ffmpeg...")

# Compile silent mp4 (H.264, 24fps)
cmd = [
    "/opt/homebrew/bin/ffmpeg",
    "-y",
    "-r", str(FPS),
    "-i", f"{OUT_DIR}/frame_%04d.png",
    "-c:v", "libx264",
    "-pix_fmt", "yuv420p",
    "-crf", "20",
    VIDEO_OUT
]
subprocess.run(cmd, check=True)
print(f"Video compiled successfully at {VIDEO_OUT}!")
