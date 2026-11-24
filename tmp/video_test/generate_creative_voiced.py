import os
import math
import random
import subprocess
from PIL import Image, ImageDraw, ImageFont

# Canvas dimensions
W, H = 1080, 1080
FPS = 24
TOTAL_SECONDS = 50.8
TOTAL_FRAMES = int(FPS * TOTAL_SECONDS)

OUT_DIR = "tmp/video_test/frames_creative"
os.makedirs(OUT_DIR, exist_ok=True)

AUDIO_FILE = "tmp/video_test/vo_fun.mp3"
VIDEO_OUT = "docs/sample_video/cartoon_izah_creative_sesli.mp4"

# Fonts
FONT_TITLE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 38)
FONT_SUB = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 24)
FONT_QUESTION = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 33)
FONT_OPTION = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 28)
FONT_EXPLAIN = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 22)
FONT_BUBBLE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 26)
FONT_COMIC = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 32)
FONT_COMIC_LG = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 44)
FONT_BADGE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 20)
FONT_RULE_TITLE = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 32)
FONT_RULE_BODY = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 24)

# Colors
PRIMARY = (99, 102, 241)       # Vibrant Indigo
CARD_BORDER = (226, 232, 240)
TEXT_DARK = (15, 23, 42)
TEXT_MUTED = (100, 116, 139)
CORRECT_GREEN = (16, 185, 129)
WRONG_RED = (239, 68, 68)
GOLD = (245, 158, 11)
CYAN = (6, 182, 212)
PINK = (236, 72, 153)

# Pre-generate confetti data for deterministic party physics
random.seed(42)
CONFETTI = []
CONFETTI_COLORS = [
    (239, 68, 68), (16, 185, 129), (59, 130, 246),
    (245, 158, 11), (236, 72, 153), (139, 92, 246)
]
for _ in range(60):
    CONFETTI.append({
        'x': random.uniform(50, W - 50),
        'start_y': random.uniform(-100, 100),
        'speed': random.uniform(180, 320),
        'size': random.uniform(10, 18),
        'color': random.choice(CONFETTI_COLORS),
        'rot_speed': random.uniform(3, 8),
        'phase': random.uniform(0, math.pi * 2)
    })

def clamp(v, min_v, max_v):
    return max(min_v, min(v, max_v))

def draw_star(draw, cx, cy, size, color, rot=0):
    """Draws 4-point cartoon sparkle star."""
    pts = []
    for i in range(8):
        angle = rot + i * (math.pi / 4)
        r = size if (i % 2 == 0) else (size * 0.35)
        pts.append((cx + r * math.cos(angle), cy + r * math.sin(angle)))
    draw.polygon(pts, fill=color)

def draw_comic_burst(draw, cx, cy, rx, ry, color, outline_col=None):
    """Draws a spiky comic-book action burst."""
    points = []
    num_spikes = 16
    for i in range(num_spikes * 2):
        angle = i * (math.pi / num_spikes)
        rad_x = rx if (i % 2 == 0) else (rx * 0.65)
        rad_y = ry if (i % 2 == 0) else (ry * 0.65)
        px = cx + rad_x * math.cos(angle)
        py = cy + rad_y * math.sin(angle)
        points.append((px, py))
    draw.polygon(points, fill=color, outline=outline_col, width=3 if outline_col else 0)

def draw_mascot(draw, cx, cy, scale, t_sec, pose="idle", blink=0.0):
    """
    Draws rich animated cartoon owl mascot with squash/stretch & props!
    Poses: 'idle', 'detective', 'roast', 'star_eyes', 'party'
    """
    # Squash & stretch based on breathing / jumping
    if pose == 'party':
        jump = math.sin(t_sec * 8) * 16
        scale_x = scale * (1.0 - jump * 0.005)
        scale_y = scale * (1.0 + jump * 0.005)
        cy = cy + jump
    else:
        breathe = math.sin(t_sec * 4) * 0.03
        scale_x = scale * (1.0 - breathe)
        scale_y = scale * (1.0 + breathe)

    r_body = 86 * scale_y
    r_body_w = 86 * scale_x
    
    # Shadow
    draw.ellipse([
        (cx - r_body_w * 0.9, cy + r_body * 0.8),
        (cx + r_body_w * 0.9, cy + r_body * 1.1)
    ], fill=(200, 215, 235))
    
    # Feet
    foot_col = (245, 158, 11)
    for fx in [cx - 32 * scale_x, cx + 32 * scale_x]:
        draw.ellipse([(fx - 16 * scale_x, cy + r_body * 0.88), (fx + 16 * scale_x, cy + r_body * 1.08)], fill=foot_col)
    
    # Body (Warm amber orange)
    draw.ellipse([
        (cx - r_body_w, cy - r_body),
        (cx + r_body_w, cy + r_body)
    ], fill=(245, 166, 35))
    
    # Belly (warm cream)
    draw.ellipse([
        (cx - r_body_w * 0.65, cy - r_body * 0.1),
        (cx + r_body_w * 0.65, cy + r_body * 0.88)
    ], fill=(254, 243, 199))
    
    # Cheeks (Blushing pink)
    blush_col = (251, 146, 60)
    draw.ellipse([(cx - 68 * scale_x, cy + 12 * scale_y), (cx - 38 * scale_x, cy + 32 * scale_y)], fill=blush_col)
    draw.ellipse([(cx + 38 * scale_x, cy + 12 * scale_y), (cx + 68 * scale_x, cy + 32 * scale_y)], fill=blush_col)

    # Eyes & Expressions
    eye_r = 29 * scale_x
    for is_right, ex in enumerate([cx - 38 * scale_x, cx + 38 * scale_x]):
        if pose == 'star_eyes':
            # Anime glowing star eyes!
            draw.ellipse([(ex - eye_r, cy - eye_r), (ex + eye_r, cy + eye_r)], fill=(255, 255, 255), outline=(30, 41, 59), width=3)
            draw_star(draw, ex, cy, size=eye_r * 0.8, color=(245, 158, 11), rot=t_sec * 3)
            draw_star(draw, ex, cy, size=eye_r * 0.45, color=(254, 240, 138), rot=-t_sec * 2)
        elif pose == 'roast' and not is_right:
            # One eyebrow raised, cheeky look
            draw.ellipse([(ex - eye_r, cy - eye_r), (ex + eye_r, cy + eye_r)], fill=(255, 255, 255), outline=(30, 41, 59), width=3)
            draw.ellipse([(ex - eye_r * 0.4, cy - eye_r * 0.3), (ex + eye_r * 0.4, cy + eye_r * 0.3)], fill=(30, 41, 59))
            # Eyebrow high up
            draw.line([(ex - eye_r * 0.9, cy - eye_r * 1.3), (ex + eye_r * 0.9, cy - eye_r * 1.5)], fill=(30, 41, 59), width=4)
        else:
            eh = eye_r * (1.0 - blink * 0.88)
            draw.ellipse([(ex - eye_r, cy - eh), (ex + eye_r, cy + eh)], fill=(255, 255, 255), outline=(30, 41, 59), width=3)
            if blink < 0.7:
                pr = 14 * scale_x
                px = ex - (4 * scale_x if pose in ['detective', 'roast'] else 0)
                draw.ellipse([(px - pr, cy - pr * (1 - blink)), (px + pr, cy + pr * (1 - blink))], fill=(30, 41, 59))
                # Catchlights
                draw.ellipse([(px - pr * 0.5, cy - pr * 0.55), (px, cy - pr * 0.05)], fill=(255, 255, 255))
                draw.ellipse([(px + pr * 0.2, cy + pr * 0.2), (px + pr * 0.45, cy + pr * 0.45)], fill=(255, 255, 255))

    # Beak
    draw.polygon([
        (cx - 13 * scale_x, cy - 2 * scale_y),
        (cx + 13 * scale_x, cy - 2 * scale_y),
        (cx, cy + 18 * scale_y)
    ], fill=(234, 88, 12))
    
    # Wings & Props
    if pose == 'detective':
        # Left wing holding giant magnifying glass
        draw.polygon([(cx - r_body_w * 0.7, cy), (cx - r_body_w * 1.4, cy - 30 * scale_y), (cx - r_body_w * 0.8, cy + 40 * scale_y)], fill=(217, 119, 6))
        # Magnifying glass
        mg_x = cx - r_body_w * 1.5
        mg_y = cy - 40 * scale_y
        draw.line([(mg_x, mg_y), (mg_x - 30, mg_y - 30)], fill=(120, 53, 15), width=8)
        draw.ellipse([(mg_x - 55, mg_y - 55), (mg_x - 5, mg_y - 5)], fill=(224, 242, 254, 180), outline=(56, 189, 248), width=5)
        # Right wing resting
        draw.polygon([(cx + r_body_w * 0.8, cy), (cx + r_body_w * 1.25, cy + 35 * scale_y), (cx + r_body_w * 0.7, cy + 55 * scale_y)], fill=(217, 119, 6))
    elif pose == 'party':
        # Both wings waving in the air!
        w_wave = math.sin(t_sec * 10) * 20
        draw.polygon([(cx - r_body_w * 0.7, cy), (cx - r_body_w * 1.5, cy - 70 * scale_y + w_wave), (cx - r_body_w * 0.8, cy + 30 * scale_y)], fill=(217, 119, 6))
        draw.polygon([(cx + r_body_w * 0.7, cy), (cx + r_body_w * 1.5, cy - 70 * scale_y - w_wave), (cx + r_body_w * 0.8, cy + 30 * scale_y)], fill=(217, 119, 6))
        # Gold medal on chest
        draw.ellipse([(cx - 18, cy + 35 * scale_y), (cx + 18, cy + 71 * scale_y)], fill=(245, 158, 11), outline=(254, 240, 138), width=3)
        draw.text((cx, cy + 53 * scale_y), "★", font=FONT_BADGE, fill=(255, 255, 255), anchor="mm")
        draw.line([(cx - 12, cy + 22 * scale_y), (cx - 18, cy + 38 * scale_y)], fill=(220, 38, 38), width=4)
        draw.line([(cx + 12, cy + 22 * scale_y), (cx + 18, cy + 38 * scale_y)], fill=(220, 38, 38), width=4)
    else:
        # Default wing positions with slight bounce
        draw.polygon([(cx - r_body_w * 0.8, cy), (cx - r_body_w * 1.3, cy + 35 * scale_y), (cx - r_body_w * 0.7, cy + 55 * scale_y)], fill=(217, 119, 6))
        draw.polygon([(cx + r_body_w * 0.8, cy), (cx + r_body_w * 1.3, cy + 35 * scale_y), (cx + r_body_w * 0.7, cy + 55 * scale_y)], fill=(217, 119, 6))

    # Graduation Cap
    cap_cx = cx
    cap_cy = cy - r_body * 0.94
    cap_w = 105 * scale_x
    cap_h = 40 * scale_y
    draw.polygon([
        (cap_cx, cap_cy - cap_h),
        (cap_cx + cap_w, cap_cy),
        (cap_cx, cap_cy + cap_h),
        (cap_cx - cap_w, cap_cy)
    ], fill=(30, 41, 59))
    draw.rectangle([
        (cap_cx - 42 * scale_x, cap_cy),
        (cap_cx + 42 * scale_x, cap_cy + 20 * scale_y)
    ], fill=(15, 23, 42))
    # Golden Tassel (swings playfully!)
    tassel_swing = math.sin(t_sec * 6) * 12
    draw.line([(cap_cx, cap_cy), (cap_cx + cap_w * 0.72 + tassel_swing, cap_cy + 28 * scale_y)], fill=(245, 158, 11), width=int(4 * scale_x))
    draw.ellipse([(cap_cx + cap_w * 0.72 + tassel_swing - 6, cap_cy + 26 * scale_y), (cap_cx + cap_w * 0.72 + tassel_swing + 6, cap_cy + 40 * scale_y)], fill=(245, 158, 11))

def draw_scanner_demo(draw, cx, cy, t_phase):
    """
    Cute animated mini scanner demonstrating the paper entering and laser scanning!
    """
    sw, sh = 280, 110
    # Scanner Base
    draw.rounded_rectangle([(cx - sw/2, cy - sh/2), (cx + sw/2, cy + sh/2)], radius=18, fill=(241, 245, 249), outline=(148, 163, 184), width=3)
    # Glass bed
    draw.rounded_rectangle([(cx - sw/2 + 20, cy - sh/2 + 15), (cx + sw/2 - 20, cy + sh/2 - 15)], radius=10, fill=(207, 250, 254), outline=(6, 182, 212), width=2)
    
    # Paper sliding into scanner
    paper_progress = (t_phase * 1.5) % 1.0
    paper_x = (cx - 70) + paper_progress * 90
    draw.rounded_rectangle([(paper_x - 35, cy - 30), (paper_x + 35, cy + 30)], radius=4, fill=(255, 255, 255), outline=(203, 213, 225), width=2)
    # Text lines on paper
    draw.line([(paper_x - 22, cy - 14), (paper_x + 22, cy - 14)], fill=(148, 163, 184), width=2)
    draw.line([(paper_x - 22, cy), (paper_x + 15, cy)], fill=(148, 163, 184), width=2)
    draw.line([(paper_x - 22, cy + 14), (paper_x + 20, cy + 14)], fill=(148, 163, 184), width=2)
    
    # Sweeping Cyan Laser Beam!
    laser_x = (cx - sw/2 + 30) + ((math.sin(t_phase * 12) + 1) / 2) * (sw - 60)
    draw.line([(laser_x, cy - sh/2 + 15), (laser_x, cy + sh/2 - 15)], fill=(6, 182, 212), width=5)
    # Laser Glow
    draw.ellipse([(laser_x - 8, cy - 8), (laser_x + 8, cy + 8)], fill=(165, 243, 252))

print(f"Rendering {TOTAL_FRAMES} high-energy creative frames...")

for f in range(TOTAL_FRAMES):
    t_sec = f / FPS
    
    # Joyful background with dynamic pastel gradient & floating bubbles
    img = Image.new('RGB', (W, H), (248, 250, 255))
    draw = ImageDraw.Draw(img)
    
    # Floating playful background bubbles & particles
    for i in range(16):
        bx = (i * 73 + t_sec * 20) % (W + 60) - 30
        by = (i * 127 + math.sin(t_sec * 2 + i) * 35) % H
        b_rad = 12 + (i % 4) * 8
        draw.ellipse([(bx - b_rad, by - b_rad), (bx + b_rad, by + b_rad)], fill=(238, 242, 255))
    
    # 1. Header Bar with Hazırol Badge & Energy Tag
    draw.rounded_rectangle([(50, 20), (W - 50, 100)], radius=24, fill=(30, 41, 59))
    draw.text((80, 60), "🎓 HAZIROL", font=FONT_TITLE, fill=(255, 255, 255), anchor="lm")
    
    # Pulsing colorful "İNFORMATİKA ŞOU" badge
    tag_pulse = math.sin(t_sec * 6) * 3
    draw.rounded_rectangle([(W - 360 - tag_pulse, 36 - tag_pulse), (W - 70 + tag_pulse, 84 + tag_pulse)], radius=16, fill=(236, 72, 153))
    draw.text((W - 215, 60), "🔥 CANLI VİDEO İZAH", font=FONT_SUB, fill=(255, 255, 255), anchor="mm")
    
    # 2. Question Card (Always visible, animated)
    q_top = 115
    q_height = 135
    draw.rounded_rectangle([(50, q_top), (W - 50, q_top + q_height)], radius=24, fill=(255, 255, 255), outline=CARD_BORDER, width=2)
    # Subject badge
    draw.rounded_rectangle([(80, q_top + 16), (360, q_top + 48)], radius=10, fill=(238, 242, 255))
    draw.text((220, q_top + 32), "İNFORMATİKA • QURĞULAR", font=FONT_BADGE, fill=PRIMARY, anchor="mm")
    
    # Question text with pulsating keyword
    draw.text((80, q_top + 88), "Hansı qurğu məlumatı kompüterə", font=FONT_QUESTION, fill=TEXT_DARK, anchor="lm")
    # Glowing keyword "DAXİL"
    kw_glow = math.sin(t_sec * 8) * 3
    draw.rounded_rectangle([(615 - kw_glow, q_top + 68 - kw_glow), (745 + kw_glow, q_top + 108 + kw_glow)], radius=10, fill=(254, 240, 138))
    draw.text((680, q_top + 88), "DAXİL", font=FONT_QUESTION, fill=(180, 83, 9), anchor="mm")
    draw.text((760, q_top + 88), "edir?", font=FONT_QUESTION, fill=TEXT_DARK, anchor="lm")

    # Options timing & states based on vo_fun.vtt:
    # Monitor: 14.0s - 22.7s (eliminated at ~20.5s)
    # Printer: 22.7s - 28.5s (eliminated at ~26.5s)
    # Dinamik: 28.5s - 33.6s (eliminated at ~32.0s)
    # Skaner: 33.6s+ (winner at 37.3s+)
    options = [
        ("A", "Monitor 🖥️", "Təsviri ekrana verir ➔ XARİCƏ ÇIXARIR! 📺", (14.0, 22.7), 20.5, False),
        ("B", "Printer 🖨️", "Kağızı bayıra çap edib atır ➔ XARİCETMƏ! 📄", (22.7, 28.5), 26.5, False),
        ("C", "Skaner 📄➡️💻", "Kağızı oxuyub beyninə ötürür ➔ DAXİLETMƏ! 📥", (33.6, 50.8), None, True),
        ("D", "Dinamik 🔊", "Mahnını oxuyub səsi çölə yayır ➔ XARİCETMƏ! 🎶", (28.5, 33.6), 32.0, False)
    ]
    
    opt_y_start = 270
    opt_h = 96
    opt_gap = 16
    
    # Hide options if golden rule is dominating at end (41.4s to 48.0s)
    show_options = True
    
    for idx, (label, title, sub, (hi_start, hi_end), elim_time, is_correct) in enumerate(options):
        oy = opt_y_start + idx * (opt_h + opt_gap)
        
        is_active = (hi_start <= t_sec <= hi_end)
        is_eliminated = (elim_time is not None and t_sec >= elim_time)
        is_winner = (is_correct and t_sec >= 37.3)
        
        # Tilt and scale physics
        tilt_angle = 0
        card_scale = 1.0
        
        if is_winner:
            pulse = math.sin((t_sec - 37.3) * 8) * 4
            draw.rounded_rectangle([(44 - pulse, oy - pulse), (W - 44 + pulse, oy + opt_h + pulse)], radius=24, fill=(236, 253, 245), outline=CORRECT_GREEN, width=4)
            badge_bg = CORRECT_GREEN
            badge_fg = (255, 255, 255)
            t_col = (6, 95, 70)
            sub_col = (4, 120, 87)
        elif is_eliminated:
            draw.rounded_rectangle([(50, oy), (W - 50, oy + opt_h)], radius=22, fill=(248, 250, 252), outline=(226, 232, 240), width=2)
            badge_bg = (241, 245, 249)
            badge_fg = TEXT_MUTED
            t_col = TEXT_MUTED
            sub_col = (148, 163, 184)
        elif is_active:
            # Active spotlight zoom
            draw.rounded_rectangle([(46, oy), (W - 46, oy + opt_h)], radius=24, fill=(255, 251, 235), outline=(245, 158, 11), width=4)
            badge_bg = (245, 158, 11)
            badge_fg = (255, 255, 255)
            t_col = TEXT_DARK
            sub_col = (180, 83, 9)
        else:
            draw.rounded_rectangle([(50, oy), (W - 50, oy + opt_h)], radius=22, fill=(255, 255, 255), outline=CARD_BORDER, width=2)
            badge_bg = (238, 242, 255)
            badge_fg = PRIMARY
            t_col = TEXT_DARK
            sub_col = TEXT_MUTED
            
        # Circle badge
        bcx = 100
        bcy = oy + opt_h / 2
        draw.ellipse([(bcx - 26, bcy - 26), (bcx + 26, bcy + 26)], fill=badge_bg)
        draw.text((bcx, bcy), label, font=FONT_OPTION, fill=badge_fg, anchor="mm")
        
        # Text
        draw.text((150, oy + 32), title, font=FONT_OPTION, fill=t_col, anchor="lm")
        draw.text((150, oy + 68), sub, font=FONT_EXPLAIN, fill=sub_col, anchor="lm")
        
        # Comic Action Stamp / Winner Stamp
        if is_winner:
            draw.rounded_rectangle([(W - 250, oy + 20), (W - 75, oy + opt_h - 20)], radius=18, fill=CORRECT_GREEN)
            draw.text((W - 162, oy + opt_h / 2), "DÜZGÜNDÜR! 🌟", font=FONT_BADGE, fill=(255, 255, 255), anchor="mm")
        elif is_eliminated:
            # Giant Comic Stamp: "ÇIXDI! ❌"
            stamp_w, stamp_h = 160, 48
            sx1 = W - 240
            sy1 = oy + (opt_h - stamp_h) / 2
            draw.rounded_rectangle([(sx1, sy1), (sx1 + stamp_w, sy1 + stamp_h)], radius=12, fill=(254, 226, 226), outline=WRONG_RED, width=3)
            draw.text((sx1 + stamp_w / 2, sy1 + stamp_h / 2), "ÇIXDI! ❌", font=FONT_BADGE, fill=WRONG_RED, anchor="mm")

    # 3. Dynamic Center Stage for Specific Scenes
    # Skaner demonstration (35.0s - 41.0s)
    if 35.0 <= t_sec <= 41.2:
        # Mini Scanner animated popup
        draw_scanner_demo(draw, cx=360, cy=740, t_phase=t_sec)
        # Comic sound effect bubble: "VZZZZT! ⚡"
        draw_comic_burst(draw, cx=540, cy=720, rx=75, ry=35, color=(254, 240, 138), outline_col=(234, 88, 12))
        draw.text((540, 720), "VZZZT! ⚡", font=FONT_COMIC, fill=(180, 83, 9), anchor="mm")
    
    # 4. Golden Rule Epic Card (41.4s - 48.0s)
    if 41.4 <= t_sec <= 48.0:
        # Golden Rule Super Banner
        card_pulse = math.sin((t_sec - 41.4) * 6) * 4
        draw.rounded_rectangle([(50 - card_pulse, 720 - card_pulse), (W - 320 + card_pulse, 875 + card_pulse)], radius=24, fill=(255, 251, 235), outline=(245, 158, 11), width=4)
        draw.text((70, 755), "🏆 QIZIL QAYDA (YADDA SAXLA):", font=FONT_RULE_TITLE, fill=(180, 83, 9), anchor="lm")
        draw.text((70, 795), "• Kənardan ➔ İÇƏRİ girirsə = DAXİLETMƏ! 📥", font=FONT_RULE_BODY, fill=(146, 64, 14), anchor="lm")
        draw.text((70, 832), "• Kompüterdən ➔ BAYIRA çıxırsa = XARİCETMƏ! 📤", font=FONT_RULE_BODY, fill=(146, 64, 14), anchor="lm")
        draw_star(draw, W - 350, 740, size=22, color=(245, 158, 11), rot=t_sec * 4)

    # 5. Mascot & Speech Bubble
    mascot_x = W - 165
    mascot_y = 920
    
    blink_cycle = (t_sec % 2.5)
    blink = 1.0 if (2.3 < blink_cycle < 2.45) else 0.0
    
    # Determine pose
    if t_sec < 4.0:
        pose = 'star_eyes'
    elif 4.0 <= t_sec < 14.0:
        pose = 'detective'
    elif 14.0 <= t_sec < 33.6:
        pose = 'roast'
    elif 33.6 <= t_sec < 41.4:
        pose = 'star_eyes'
    else:
        pose = 'party'
        
    draw_mascot(draw, mascot_x, mascot_y, scale=1.0, t_sec=t_sec, pose=pose, blink=blink)
    
    # Dynamic Speech Bubble based on timestamps
    if t_sec < 3.8:
        bubble_text = "Salam dostum! Gəl bu sualı\ndarmadağın edək! 🔥"
    elif t_sec < 8.0:
        bubble_text = "Elə izah edəcəyəm ki,\nheç vaxt unutmayacaqsan! 💡"
    elif t_sec < 12.0:
        bubble_text = "Sual: Məlumatı kompüterə\nDAXİL edən qurğu hansıdır? 👀"
    elif t_sec < 16.0:
        bubble_text = "Monitor? Qardaşım, monitor\nsənə kino göstərir! 🖥️"
    elif t_sec < 22.7:
        bubble_text = "O bayıra baxır, yəni\nXARİCETMƏDİR! Getdi! ❌"
    elif t_sec < 28.5:
        bubble_text = "Printer kağızı bayıra atır,\nbu da XARİCETMƏDİR! 🖨️❌"
    elif t_sec < 33.6:
        bubble_text = "Dinamik mahnı oxuyur, səsi\nçölə yayır! Bu da getdi! 🔊❌"
    elif t_sec < 37.3:
        bubble_text = "Bəs Skaner? Bax bu tam\nbaşqa məsələdir! 🤩"
    elif t_sec < 41.4:
        bubble_text = "Kağızı qoyursan, vııızt edib\nşəkli beyninə ötürür! ⚡📥"
    elif t_sec < 45.0:
        bubble_text = "Qızıl qayda: Kənardan içəri\ngirirsə — DAXİLETMƏDİR! 🏆"
    elif t_sec < 48.0:
        bubble_text = "Düzgün cavab: C bəndi,\nSkaner! Əla nəticə! 🚀"
    else:
        bubble_text = "Hazırol ilə sən artıq\nqalibsən! Təbriklər! 🥳🎓"
        
    # Bubble position
    draw.rounded_rectangle([(50, 895), (W - 320, 1025)], radius=24, fill=(255, 255, 255), outline=PRIMARY, width=3)
    # Speech bubble tail pointing right to mascot
    draw.polygon([(W - 324, 945), (W - 295, 960), (W - 324, 975)], fill=(255, 255, 255))
    draw.line([(W - 324, 945), (W - 295, 960)], fill=PRIMARY, width=3)
    draw.line([(W - 295, 960), (W - 324, 975)], fill=PRIMARY, width=3)
    
    lines = bubble_text.split("\n")
    start_y = 925 if len(lines) == 2 else 945
    for i, line in enumerate(lines):
        draw.text(((50 + W - 320) / 2, start_y + i * 36), line, font=FONT_BUBBLE, fill=TEXT_DARK, anchor="mm")

    # 6. Final Confetti Party (t_sec >= 45.0)
    if t_sec >= 45.0:
        t_party = t_sec - 45.0
        for p in CONFETTI:
            py = (p['start_y'] + t_party * p['speed']) % (H + 50)
            px = p['x'] + math.sin(t_party * 3 + p['phase']) * 30
            prot = t_party * p['rot_speed']
            # Draw spinning confetti rect
            ps = p['size']
            pts = [
                (px + ps * math.cos(prot), py + ps * math.sin(prot)),
                (px - ps * math.sin(prot), py + ps * math.cos(prot)),
                (px - ps * math.cos(prot), py - ps * math.sin(prot)),
                (px + ps * math.sin(prot), py - ps * math.cos(prot))
            ]
            draw.polygon(pts, fill=p['color'])

    frame_path = os.path.join(OUT_DIR, f"frame_{f:04d}.png")
    img.save(frame_path)

print(f"Generated {TOTAL_FRAMES} frames. Merging with {AUDIO_FILE} using ffmpeg...")

cmd = [
    "/opt/homebrew/bin/ffmpeg",
    "-y",
    "-r", str(FPS),
    "-i", f"{OUT_DIR}/frame_%04d.png",
    "-i", AUDIO_FILE,
    "-c:v", "libx264",
    "-pix_fmt", "yuv420p",
    "-crf", "19",
    "-c:a", "aac",
    "-b:a", "128k",
    "-shortest",
    VIDEO_OUT
]
subprocess.run(cmd, check=True)
print(f"Ultra-creative cartoon video ready at {VIDEO_OUT}!")
