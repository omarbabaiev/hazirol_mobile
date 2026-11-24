import os
import math
import subprocess
from PIL import Image, ImageDraw, ImageFont

# Canvas dimensions
W, H = 1080, 1080
FPS = 24
TOTAL_SECONDS = 38.4
TOTAL_FRAMES = int(FPS * TOTAL_SECONDS)

OUT_DIR = "tmp/video_test/frames_detailed"
os.makedirs(OUT_DIR, exist_ok=True)

AUDIO_FILE = "tmp/video_test/vo_detailed.mp3"
VIDEO_OUT = "docs/sample_video/cartoon_izah_sesli_detalli.mp4"
os.makedirs("docs/sample_video", exist_ok=True)

# Fonts
FONT_HEADING = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 38)
FONT_SUB = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 24)
FONT_QUESTION = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 32)
FONT_OPTION = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 28)
FONT_EXPLAIN = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 22)
FONT_BUBBLE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 25)
FONT_BADGE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 20)
FONT_RULE_TITLE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 30)
FONT_RULE_BODY = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 23)

# Colors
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

def clamp(v, min_v, max_v):
    return max(min_v, min(v, max_v))

def draw_mascot(draw, cx, cy, scale, blink, wing_up=False, wing_point_c=False, winking=False, happy=False):
    """Draws cute cartoon owl mascot with graduation cap."""
    r_body = 86 * scale
    
    # Body shadow
    draw.ellipse([
        (cx - r_body * 0.9, cy + r_body * 0.8),
        (cx + r_body * 0.9, cy + r_body * 1.1)
    ], fill=(205, 215, 230))
    
    # Feet
    foot_col = (245, 158, 11)
    for fx in [cx - 32 * scale, cx + 32 * scale]:
        draw.ellipse([(fx - 16 * scale, cy + r_body * 0.88), (fx + 16 * scale, cy + r_body * 1.06)], fill=foot_col)
    
    # Body (Warm golden amber)
    draw.ellipse([
        (cx - r_body, cy - r_body),
        (cx + r_body, cy + r_body)
    ], fill=(245, 166, 35))
    
    # Belly (soft warm cream)
    draw.ellipse([
        (cx - r_body * 0.65, cy - r_body * 0.1),
        (cx + r_body * 0.65, cy + r_body * 0.88)
    ], fill=(254, 243, 199))
    
    # Cheeks
    blush_col = (251, 146, 60)
    draw.ellipse([(cx - 68 * scale, cy + 12 * scale), (cx - 38 * scale, cy + 32 * scale)], fill=blush_col)
    draw.ellipse([(cx + 38 * scale, cy + 12 * scale), (cx + 68 * scale, cy + 32 * scale)], fill=blush_col)

    # Eyes
    eye_r = 29 * scale
    for is_right, ex in enumerate([cx - 38 * scale, cx + 38 * scale]):
        if is_right and winking:
            draw.arc([(ex - eye_r, cy - 18 * scale), (ex + eye_r, cy + 12 * scale)], start=0, end=180, fill=(30, 41, 59), width=int(6 * scale))
        else:
            eh = eye_r * (1.0 - blink * 0.88)
            draw.ellipse([(ex - eye_r, cy - eh), (ex + eye_r, cy + eh)], fill=(255, 255, 255), outline=(30, 41, 59), width=int(3 * scale))
            if blink < 0.7:
                pr = 14 * scale
                py = cy
                px = ex + (3 * scale if (wing_up or wing_point_c) else 0)
                draw.ellipse([(px - pr, py - pr * (1 - blink)), (px + pr, py + pr * (1 - blink))], fill=(30, 41, 59))
                # Catchlight
                draw.ellipse([(px - pr * 0.5, py - pr * 0.55), (px, py - pr * 0.05)], fill=(255, 255, 255))
    
    # Beak
    draw.polygon([
        (cx - 13 * scale, cy - 2 * scale),
        (cx + 13 * scale, cy - 2 * scale),
        (cx, cy + 18 * scale)
    ], fill=(234, 88, 12))
    
    # Wings
    if wing_point_c:
        # Pointing high left towards option C
        draw.polygon([
            (cx - r_body * 0.7, cy),
            (cx - r_body * 1.6, cy - 50 * scale),
            (cx - r_body * 0.9, cy + 40 * scale)
        ], fill=(217, 119, 6))
        draw.polygon([
            (cx + r_body * 0.7, cy),
            (cx + r_body * 1.4, cy - 40 * scale),
            (cx + r_body * 0.8, cy + 50 * scale)
        ], fill=(217, 119, 6))
    elif wing_up:
        # Wing pointing up
        draw.polygon([
            (cx - r_body * 0.7, cy),
            (cx - r_body * 1.5, cy - 45 * scale),
            (cx - r_body * 0.8, cy + 45 * scale)
        ], fill=(217, 119, 6))
        draw.polygon([
            (cx + r_body * 0.8, cy),
            (cx + r_body * 1.25, cy + 35 * scale),
            (cx + r_body * 0.7, cy + 55 * scale)
        ], fill=(217, 119, 6))
    else:
        # Resting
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
    cap_cy = cy - r_body * 0.94
    cap_w = 105 * scale
    cap_h = 40 * scale
    draw.polygon([
        (cap_cx, cap_cy - cap_h),
        (cap_cx + cap_w, cap_cy),
        (cap_cx, cap_cy + cap_h),
        (cap_cx - cap_w, cap_cy)
    ], fill=(30, 41, 59))
    draw.rectangle([
        (cap_cx - 42 * scale, cap_cy),
        (cap_cx + 42 * scale, cap_cy + 20 * scale)
    ], fill=(15, 23, 42))
    # Golden Tassel
    draw.line([(cap_cx, cap_cy), (cap_cx + cap_w * 0.72, cap_cy + 28 * scale)], fill=(245, 158, 11), width=int(4 * scale))
    draw.ellipse([(cap_cx + cap_w * 0.72 - 6 * scale, cap_cy + 26 * scale), (cap_cx + cap_w * 0.72 + 6 * scale, cap_cy + 40 * scale)], fill=(245, 158, 11))

def draw_speech_bubble(draw, x, y, w, h, text):
    """Draws speech bubble with clear text."""
    draw.rounded_rectangle([(x, y), (x + w, y + h)], radius=24, fill=(255, 255, 255), outline=(79, 70, 229), width=3)
    # Tail pointing right towards mascot
    draw.polygon([(x + w - 4, y + h * 0.55), (x + w + 24, y + h * 0.72), (x + w - 4, y + h * 0.85)], fill=(255, 255, 255))
    draw.line([(x + w - 4, y + h * 0.55), (x + w + 24, y + h * 0.72)], fill=(79, 70, 229), width=3)
    draw.line([(x + w + 24, y + h * 0.72), (x + w - 4, y + h * 0.85)], fill=(79, 70, 229), width=3)
    
    lines = text.split("\n")
    line_h = 32
    start_y = y + (h - len(lines) * line_h) / 2 + 16
    for i, line in enumerate(lines):
        draw.text((x + w / 2, start_y + i * line_h), line, font=FONT_BUBBLE, fill=TEXT_DARK, anchor="mm")

def draw_stars(draw, cx, cy, count, radius, phase):
    """Draws cartoon celebration stars."""
    for i in range(count):
        angle = (2 * math.pi / count) * i + phase
        r = radius + 14 * math.sin(phase * 3 + i)
        sx = cx + r * math.cos(angle)
        sy = cy + r * math.sin(angle)
        star_size = 14 + 5 * math.sin(phase * 4 + i)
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

print(f"Rendering {TOTAL_FRAMES} detailed frames...")

for f in range(TOTAL_FRAMES):
    t_sec = f / FPS
    
    img = Image.new('RGB', (W, H), (245, 247, 252))
    draw = ImageDraw.Draw(img)
    
    # Background subtle grid pattern
    for gx in range(40, W, 80):
        for gy in range(40, H, 80):
            draw.ellipse([(gx - 3, gy - 3), (gx + 3, gy + 3)], fill=(226, 232, 240))
            
    # 1. Header Bar
    draw.rounded_rectangle([(50, 25), (W - 50, 105)], radius=22, fill=(30, 41, 59))
    draw.text((80, 65), "🎓 HAZIROL", font=FONT_HEADING, fill=(255, 255, 255), anchor="lm")
    draw.rounded_rectangle([(W - 330, 42), (W - 80, 88)], radius=15, fill=(79, 70, 229))
    draw.text((W - 205, 65), "DƏRİN İZAH • AUDIO", font=FONT_SUB, fill=(255, 255, 255), anchor="mm")
    
    # 2. Concept Comparison Mini-Banner (0.0s to 7.0s and during rule recap)
    q_top = 120
    q_height = 140
    
    # Question Card
    draw.rounded_rectangle([(50, q_top), (W - 50, q_top + q_height)], radius=24, fill=(255, 255, 255), outline=CARD_BORDER, width=2)
    # Badge
    draw.rounded_rectangle([(80, q_top + 18), (360, q_top + 50)], radius=10, fill=(238, 242, 255))
    draw.text((220, q_top + 34), "İNFORMATİKA • QURĞULAR", font=FONT_BADGE, fill=(79, 70, 229), anchor="mm")
    
    # Concept tags if t_sec < 7.2
    if t_sec < 7.2:
        draw.text((80, q_top + 90), "Sual: Məlumatı kompüterə hansı qurğu DAXİL edir?", font=FONT_QUESTION, fill=TEXT_DARK, anchor="lm")
        # Visual hint
        draw.rounded_rectangle([(W - 320, q_top + 18), (W - 80, q_top + 50)], radius=10, fill=(254, 243, 199))
        draw.text((W - 200, q_top + 34), "📥 DAXİLETMƏ (INPUT)", font=FONT_BADGE, fill=(180, 83, 9), anchor="mm")
    else:
        draw.text((80, q_top + 90), "Sual: Kompüterə məlumatı hansı qurğu DAXİL edir?", font=FONT_QUESTION, fill=TEXT_DARK, anchor="lm")

    # Options data
    # (Label, Title, Subtitle, isCorrect, activeHighlightRange, eliminatedTime)
    options = [
        ("A", "Monitor", "Təsviri ekranda göstərir ➔ XARİCETMƏ (ÇIXIŞ) ❌", False, (11.6, 16.1), 13.5),
        ("B", "Printer", "Sənədi kağız üzərinə çıxarır ➔ XARİCETMƏ ❌", False, (16.1, 20.3), 18.0),
        ("C", "Skaner", "Kağızdakı təsviri rəqəmsallaşdırıb DAXİL edir! ✅", True, (23.2, 38.5), None),
        ("D", "Dinamik", "Səsi elektrik siqnalından xaricə ötürür ➔ XARİCETMƏ ❌", False, (20.3, 23.2), 21.8)
    ]
    
    opt_y_start = 280
    opt_h = 100
    opt_gap = 16
    
    # Rule popup state at t >= 29.8 and t < 34.2
    show_rule_card = (29.8 <= t_sec <= 34.2)
    
    for idx, (label, title, sub, is_corr, (hi_start, hi_end), elim_time) in enumerate(options):
        oy = opt_y_start + idx * (opt_h + opt_gap)
        
        is_active_highlight = (hi_start <= t_sec <= hi_end)
        is_eliminated = (elim_time is not None and t_sec >= elim_time)
        is_correct_final = (is_corr and t_sec >= 23.2)
        
        if is_correct_final:
            pulse = math.sin((t_sec - 23.2) * 6) * 3
            draw.rounded_rectangle([(46 - pulse, oy - pulse), (W - 46 + pulse, oy + opt_h + pulse)], radius=24, fill=(236, 253, 245), outline=CORRECT_GREEN, width=4)
            badge_bg = CORRECT_GREEN
            badge_fg = (255, 255, 255)
            t_col = (6, 95, 70)
            sub_col = (4, 120, 87)
        elif is_active_highlight and not is_eliminated:
            draw.rounded_rectangle([(48, oy), (W - 48, oy + opt_h)], radius=22, fill=(254, 242, 242), outline=WRONG_RED, width=3)
            badge_bg = WRONG_RED
            badge_fg = (255, 255, 255)
            t_col = TEXT_DARK
            sub_col = (185, 28, 28)
        elif is_eliminated:
            draw.rounded_rectangle([(50, oy), (W - 50, oy + opt_h)], radius=22, fill=(248, 250, 252), outline=(226, 232, 240), width=2)
            badge_bg = (241, 245, 249)
            badge_fg = TEXT_MUTED
            t_col = TEXT_MUTED
            sub_col = (148, 163, 184)
        else:
            draw.rounded_rectangle([(50, oy), (W - 50, oy + opt_h)], radius=22, fill=(255, 255, 255), outline=CARD_BORDER, width=2)
            badge_bg = (238, 242, 255)
            badge_fg = PRIMARY
            t_col = TEXT_DARK
            sub_col = TEXT_MUTED
            
        # Badge Circle
        bcx = 100
        bcy = oy + opt_h / 2
        draw.ellipse([(bcx - 26, bcy - 26), (bcx + 26, bcy + 26)], fill=badge_bg)
        draw.text((bcx, bcy), label, font=FONT_OPTION, fill=badge_fg, anchor="mm")
        
        # Title and sub explanation
        draw.text((150, oy + 32), title, font=FONT_OPTION, fill=t_col, anchor="lm")
        draw.text((150, oy + 70), sub, font=FONT_EXPLAIN, fill=sub_col, anchor="lm")
        
        # Status icon
        if is_correct_final:
            draw.rounded_rectangle([(W - 240, oy + 22), (W - 80, oy + opt_h - 22)], radius=16, fill=CORRECT_GREEN)
            draw.text((W - 160, oy + opt_h / 2), "DÜZGÜNDÜR", font=FONT_BADGE, fill=(255, 255, 255), anchor="mm")
        elif is_eliminated:
            cx_icon = W - 110
            cy_icon = oy + opt_h / 2
            draw.line([(cx_icon - 16, cy_icon - 16), (cx_icon + 16, cy_icon + 16)], fill=WRONG_RED, width=5)
            draw.line([(cx_icon + 16, cy_icon - 16), (cx_icon - 16, cy_icon + 16)], fill=WRONG_RED, width=5)

    # 3. Mascot & Speech Bubble area (bottom 760 to 1060)
    mascot_x = W - 170
    mascot_bounce = math.sin(t_sec * 4.5) * 6
    mascot_y = 905 + mascot_bounce
    
    blink_cycle = (t_sec % 2.8)
    blink = 1.0 if (2.6 < blink_cycle < 2.78) else 0.0
    
    # Mascot poses synchronized with speech
    pointing_c = (23.2 <= t_sec <= 29.8) or (t_sec >= 34.2)
    pointing_up = (11.6 <= t_sec < 23.2)
    winking = (35.0 <= t_sec <= 37.5)
    
    draw_mascot(draw, mascot_x, mascot_y, scale=1.0, blink=blink, wing_up=pointing_up, wing_point_c=pointing_c, winking=winking, happy=t_sec >= 23.2)
    
    # Dialogue speech bubble text (from VTT timestamps)
    if t_sec < 2.9:
        bubble_text = "Gəlin bu suala dərindən\nbaxaq! 🧐"
    elif t_sec < 7.2:
        bubble_text = "Qurğular iki yerə bölünür:\nDaxiletmə və Xaricetmə!"
    elif t_sec < 11.6:
        bubble_text = "Sual bizdən məlumatı\nDAXİL edən qurğunu soruşur."
    elif t_sec < 16.1:
        bubble_text = "Monitor görüntünü ekrana verir,\nyəni XARİCETMƏDİR! ❌"
    elif t_sec < 20.3:
        bubble_text = "Printer sənədi kağıza çıxarır,\nbu da XARİCETMƏDİR! ❌"
    elif t_sec < 23.2:
        bubble_text = "Dinamik səsi xaricə ötürür,\ndaxiletmə deyil! ❌"
    elif t_sec < 29.8:
        bubble_text = "Afərin! Skaner sənədi oxuyub\nkompüterə DAXİL edir! 📥✅"
    elif t_sec < 34.2:
        bubble_text = "Qızıl qayda: Kənardan kompüterə\nötürülürsə — DAXİLETMƏDİR! 💡"
    else:
        bubble_text = "Beləliklə, düzgün cavab:\nC bəndi, Skanerdir! 🚀"
        
    draw_speech_bubble(draw, 50, 765, 590, 115, bubble_text)
    
    # 4. Golden Rule / Result Banner (Bottom 900 to 1030)
    if show_rule_card:
        # Golden Rule Box
        draw.rounded_rectangle([(50, 895), (W - 320, 1035)], radius=22, fill=(255, 251, 235), outline=(245, 158, 11), width=3)
        draw.text((70, 928), "💡 QIZIL QAYDA (YADDA SAXLA):", font=FONT_RULE_TITLE, fill=(180, 83, 9), anchor="lm")
        draw.text((70, 968), "• Kənardan ➔ Kompüterə: Daxiletmə (Skaner, Klaviatura, Siçan)", font=FONT_RULE_BODY, fill=(146, 64, 14), anchor="lm")
        draw.text((70, 1004), "• Kompüterdən ➔ Kənara: Xaricetmə (Monitor, Printer, Dinamik)", font=FONT_RULE_BODY, fill=(146, 64, 14), anchor="lm")
    elif t_sec >= 34.2:
        # Celebration banner
        draw_stars(draw, W - 170, mascot_y - 120, count=6, radius=65, phase=(t_sec - 34.2) * 3)
        draw.rounded_rectangle([(50, 905), (W - 320, 1025)], radius=22, fill=(16, 185, 129))
        draw.text(((50 + W - 320) / 2, 945), "✅ DÜZGÜN CAVAB: C) Skaner", font=FONT_RULE_TITLE, fill=(255, 255, 255), anchor="mm")
        draw.text(((50 + W - 320) / 2, 988), "Hazırol ilə imtahan asandır! 🎓", font=FONT_SUB, fill=(209, 250, 229), anchor="mm")
    else:
        # Subtle progress indicator
        prog_w = ((W - 320) - 50) * (t_sec / TOTAL_SECONDS)
        draw.rounded_rectangle([(50, 905), (50 + prog_w, 915)], radius=5, fill=(79, 70, 229))

    frame_path = os.path.join(OUT_DIR, f"frame_{f:04d}.png")
    img.save(frame_path)

print(f"Generated {TOTAL_FRAMES} frames. Merging with audio using ffmpeg...")

cmd = [
    "/opt/homebrew/bin/ffmpeg",
    "-y",
    "-r", str(FPS),
    "-i", f"{OUT_DIR}/frame_%04d.png",
    "-i", AUDIO_FILE,
    "-c:v", "libx264",
    "-pix_fmt", "yuv420p",
    "-crf", "20",
    "-c:a", "aac",
    "-b:a", "128k",
    "-shortest",
    VIDEO_OUT
]
subprocess.run(cmd, check=True)
print(f"Final voiced video created at {VIDEO_OUT}!")
