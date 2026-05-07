from __future__ import annotations

from pathlib import Path
from typing import Iterable

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "ShuddhoMullo_Final_Project_Documentation.pdf"

BN_FONT = "/usr/share/fonts/truetype/noto/NotoSansBengali-Regular.ttf"
BN_BOLD = "/usr/share/fonts/truetype/noto/NotoSansBengali-Bold.ttf"


def register_fonts() -> None:
    pdfmetrics.registerFont(TTFont("NotoSansBengali", BN_FONT))
    pdfmetrics.registerFont(TTFont("NotoSansBengali-Bold", BN_BOLD))


def make_styles():
    styles = getSampleStyleSheet()
    styles.add(
        ParagraphStyle(
            name="BNTitle",
            parent=styles["Title"],
            fontName="NotoSansBengali-Bold",
            fontSize=26,
            leading=32,
            alignment=TA_CENTER,
            textColor=colors.HexColor("#1B4332"),
            spaceAfter=8,
        )
    )
    styles.add(
        ParagraphStyle(
            name="BNSubtitle",
            parent=styles["BodyText"],
            fontName="NotoSansBengali",
            fontSize=11,
            leading=16,
            alignment=TA_CENTER,
            textColor=colors.HexColor("#4A5A51"),
        )
    )
    styles.add(
        ParagraphStyle(
            name="Section",
            parent=styles["Heading1"],
            fontName="NotoSansBengali-Bold",
            fontSize=17,
            leading=22,
            textColor=colors.HexColor("#1B4332"),
            spaceBefore=6,
            spaceAfter=8,
        )
    )
    styles.add(
        ParagraphStyle(
            name="SubSection",
            parent=styles["Heading2"],
            fontName="NotoSansBengali-Bold",
            fontSize=12.5,
            leading=16,
            textColor=colors.HexColor("#1B2A22"),
            spaceBefore=4,
            spaceAfter=4,
        )
    )
    styles.add(
        ParagraphStyle(
            name="BNBody",
            parent=styles["BodyText"],
            fontName="NotoSansBengali",
            fontSize=10.2,
            leading=15,
            textColor=colors.HexColor("#22312A"),
            spaceAfter=5,
        )
    )
    styles.add(
        ParagraphStyle(
            name="BNSmall",
            parent=styles["BodyText"],
            fontName="NotoSansBengali",
            fontSize=9.2,
            leading=13,
            textColor=colors.HexColor("#415046"),
        )
    )
    styles.add(
        ParagraphStyle(
            name="CenterSmall",
            parent=styles["BodyText"],
            fontName="NotoSansBengali",
            fontSize=9.5,
            leading=13,
            alignment=TA_CENTER,
            textColor=colors.HexColor("#415046"),
        )
    )
    return styles


def P(text: str, style):
    return Paragraph(text, style)


def bullet_paragraphs(items: Iterable[str], styles):
    out = []
    for item in items:
        out.append(P(f"• {item}", styles["BNBody"]))
    return out


def kv_table(rows, styles):
    wrapped_rows = []
    for row_index, row in enumerate(rows):
        wrapped_rows.append(
            [
                Paragraph(
                    str(cell),
                    ParagraphStyle(
                        f"tbl-{row_index}-{col_index}-{abs(hash(str(cell))) % 100000}",
                        fontName="NotoSansBengali-Bold" if row_index == 0 else "NotoSansBengali",
                        fontSize=9.2,
                        leading=12.5,
                        textColor=colors.HexColor("#1B2A22"),
                    ),
                )
                for col_index, cell in enumerate(row)
            ]
        )

    tbl = Table(wrapped_rows, colWidths=[48 * mm, 108 * mm])
    tbl.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#E8F5EE")),
                ("TEXTCOLOR", (0, 0), (-1, -1), colors.HexColor("#1B2A22")),
                ("FONTNAME", (0, 0), (-1, -1), "NotoSansBengali"),
                ("FONTNAME", (0, 0), (-1, 0), "NotoSansBengali-Bold"),
                ("FONTSIZE", (0, 0), (-1, -1), 9.5),
                ("LEADING", (0, 0), (-1, -1), 13),
                ("GRID", (0, 0), (-1, -1), 0.5, colors.HexColor("#D6DDD8")),
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#FAFBF8")]),
                ("LEFTPADDING", (0, 0), (-1, -1), 6),
                ("RIGHTPADDING", (0, 0), (-1, -1), 6),
                ("TOPPADDING", (0, 0), (-1, -1), 6),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
            ]
        )
    )
    return tbl


def footer(canvas, doc):
    canvas.saveState()
    width, height = A4
    canvas.setStrokeColor(colors.HexColor("#D6DDD8"))
    canvas.setLineWidth(0.6)
    canvas.line(doc.leftMargin, 14 * mm, width - doc.rightMargin, 14 * mm)
    canvas.setFont("NotoSansBengali", 8.3)
    canvas.setFillColor(colors.HexColor("#4A5A51"))
    canvas.drawString(doc.leftMargin, 9 * mm, "ShuddhoMullo — Final Year Project Documentation")
    canvas.drawRightString(width - doc.rightMargin, 9 * mm, f"Page {canvas.getPageNumber()}")
    canvas.restoreState()


def title_page(styles):
    story = []
    story.append(Spacer(1, 24 * mm))
    story.append(P("ShuddhoMullo", styles["BNTitle"]))
    story.append(P("A Fair Crop Pricing Marketplace for Farmers", styles["BNSubtitle"]))
    story.append(Spacer(1, 10 * mm))
    story.append(
        P(
            "Final Year Project Documentation",
            ParagraphStyle(
                "cover",
                parent=styles["CenterSmall"],
                fontName="NotoSansBengali-Bold",
                fontSize=13,
                leading=18,
                textColor=colors.HexColor("#1B4332"),
            ),
        )
    )
    story.append(Spacer(1, 12 * mm))
    story.append(
        P(
            "এই ডকুমেন্টটি varsity group / viva panel-এর জন্য তৈরি করা হয়েছে, "
            "যাতে পুরো সিস্টেমের ধারণা, কাজের ধরণ, architecture, pricing logic, "
            "deployment flow, এবং সম্ভাব্য viva প্রশ্ন-উত্তর এক জায়গায় পাওয়া যায়।",
            styles["BNBody"],
        )
    )
    story.append(Spacer(1, 8 * mm))
    story.extend(
        [
            P("<b>Project Type:</b> Flutter Web + Mobile, Firebase-backed marketplace", styles["BNBody"]),
            P("<b>Domain:</b> agriculture, fair pricing, order settlement, admin moderation", styles["BNBody"]),
            P("<b>Live Hosting:</b> https://shuddhomullo-demo.web.app", styles["BNBody"]),
            P("<b>Repository:</b> ShuddhoMullo Flutter app and web client", styles["BNBody"]),
        ]
    )
    story.append(Spacer(1, 12 * mm))
    story.append(
        kv_table(
            [
                ["Key Point", "Summary"],
                ["Primary Goal", "Farmer er jonno transparent fair price, buyer er jonno clear final price, admin er jonno controlled settlement flow."],
                ["Core Technology", "Flutter, Riverpod, go_router, Firebase Auth, Firestore, Storage, Messaging, Hosting."],
                ["Unique Flow", "Welcome onboarding -> pricing -> comparison -> overpricing report -> admin review -> live marketplace."],
            ],
            styles,
        )
    )
    story.append(Spacer(1, 10 * mm))
    story.append(P("Prepared for academic review", styles["CenterSmall"]))
    story.append(P("Generated for final-year thesis presentation and viva discussion", styles["CenterSmall"]))
    story.append(PageBreak())
    return story


def section(title, body, styles):
    story = [P(title, styles["Section"])]
    for item in body:
        if isinstance(item, str):
            story.append(P(item, styles["BNBody"]))
        else:
            story.append(item)
    story.append(Spacer(1, 2 * mm))
    return story


def build_story(styles):
    story = title_page(styles)

    story += section(
        "1. Project Overview",
        [
            "ShuddhoMullo ekta Flutter-based agriculture marketplace jekhane farmer nijer crop add kore, production cost input dey, ar system fair price calculate kore.",
            "Buyer crop browse kore, final price dekhe, order dey, ar admin payment/settlement supervise kore.",
            "Project-er main thesis idea holo middleman-driven price opacity komano ebong farmer-ke ekta transparent pricing model deya.",
        ],
        styles,
    )

    story += section(
        "2. Problem Statement",
        [
            "Bangladesher chashira onek shomoy loksane crop bikte badhyo hoy, karon tara exact cost calculation, market comparison, ar fair pricing support paay na.",
            "Buyer-o onek shomoy original khoroch ebong market price bujhte pare na. Ete price manipulation, trust gap, ebong settlement confusion hoy.",
            "Ei project ei problem solve korte farmer, buyer, ebong admin-ke ekta controlled digital workflow-e niye ashe.",
        ],
        styles,
    )

    story += section(
        "3. Project Objectives",
        bullet_paragraphs(
            [
                "Farmer-er crop, cost, ebong land unit data structured bhabe collect kora.",
                "Fair price engine diye production cost + market data theke recommendation deya.",
                "Buyer-er jonno final price clear bhabe show kora.",
                "Admin-ke verification, NID review, listing moderation, ebong dispute handling er control deya.",
                "Notifications, support chat, profile, rating, ebong order flow maintain kora.",
            ],
            styles,
        ),
        styles,
    )

    story += section(
        "4. System at a Glance",
        [
            kv_table(
                [
                    ["Layer", "Implementation"],
                    ["Frontend", "Flutter app + Flutter web"],
                    ["State Management", "Riverpod"],
                    ["Routing", "go_router with role-based redirects"],
                    ["Auth", "Firebase Authentication"],
                    ["Database", "Cloud Firestore"],
                    ["Media Storage", "Firebase Storage / Cloudinary helpers"],
                    ["Notifications", "Firebase Messaging + Firestore inbox"],
                    ["Hosting", "Firebase Hosting for web"],
                ],
                styles,
            ),
            Spacer(1, 2 * mm),
            "App ta Bangla-English bilingual interface use kore, tai presenter / user dujon-i same system bujhte pare.",
        ],
        styles,
    )

    story += section(
        "5. User Roles",
        [
            kv_table(
                [
                    ["Role", "Responsibilities"],
                    ["Farmer", "Crop add kore, cost entry dey, price dekhe, order manage kore, NID verify kore, support e chat korte pare."],
                    ["Buyer / Trader", "Market browse kore, price compare kore, order place kore, order history dekhte pare."],
                    ["Admin", "Users review kore, NID accept/reject kore, listings moderate kore, reports check kore, transactions supervise kore."],
                ],
                styles,
            )
        ],
        styles,
    )

    story += section(
        "6. Core User Flow",
        [
            "1. User website khule welcome onboarding dekhe.",
            "2. Farmer role select kore account complete kore.",
            "3. Farmer crop add kore land size, cost, expected price, ebong location input dey.",
            "4. System fair price calculate kore ebong buyer-facing price generate kore.",
            "5. Buyer crop browse kore compare kore order dey.",
            "6. Buyer payment system-e ashe, admin settlement manage kore.",
            "7. Admin NID, reports, listing, ebong support chat review kore.",
        ],
        styles,
    )

    story += section(
        "7. Welcome Page / Onboarding",
        [
            "Website open korle first e ekta Welcome Page ashe.",
            "Ei page auto-advance kore ekta flow explanation dekhae: Welcome -> Search Price -> Compare Price -> Report Overpricing -> Admin Checks -> Start Website.",
            "Eta first-time users ke system bujhte help kore, ar returning users ke direct landing page e niye jete pare.",
            "Etar purpose holo demo presentation-e app-er logic narrative bhabe explain kora.",
        ],
        styles,
    )

    story += section(
        "8. Pricing Logic and Settlement Model",
        [
            "Farmer crop add korar shomoy expected price input dey.",
            "System er upor configurable platform margin/profit add hoy, jeita 1% to 5% range e dhora hoy.",
            "Buyer final price dekhe order kore. Buyer-er payment system/admin side e ashe.",
            "Settlement er por admin farmer-ke expected price release kore, ar platform margin retained thake.",
            "Conceptual formula:",
            "Final Buyer Price = Farmer Expected Price + Platform Margin",
            "Platform Margin = Expected Price × (1% to 5%)",
            "Example: expected price 100 Tk, margin 5% hole margin 5 Tk, final buyer price 105 Tk, farmer gets 100 Tk, platform keeps 5 Tk.",
        ],
        styles,
    )

    story += section(
        "9. Important Features",
        bullet_paragraphs(
            [
                "Crop add / edit / history / sell flow",
                "Fair price banner and market rate view",
                "NID verification upload and admin approval",
                "Buyer market browse and crop detail pages",
                "Order lifecycle and order detail pages",
                "Notifications inbox and support chat",
                "Profile edit and password change",
                "Admin dashboard, users, listings, transactions",
                "Web header with role-aware tabs",
                "Welcome onboarding and landing page",
            ],
            styles,
        ),
        styles,
    )

    story += section(
        "10. Firestore Data Model",
        [
            kv_table(
                [
                    ["Collection", "Purpose"],
                    ["users", "Primary auth/profile mirror with role and status"],
                    ["farmers", "Farmer specific profile and account state"],
                    ["buyers", "Buyer specific profile state"],
                    ["admins", "Admin mirror used for lookup and moderation"],
                    ["crops", "Crop listings, prices, locations, photos"],
                    ["costs", "Production cost records"],
                    ["priceCalculations", "Fair price history and range snapshots"],
                    ["orders", "Buyer order lifecycle"],
                    ["transactions", "Settlement and payment records"],
                    ["notifications", "In-app notification items"],
                    ["supportChats", "User-admin help chat threads"],
                    ["app_config", "Global config like update check / platform settings"],
                ],
                styles,
            )
        ],
        styles,
    )

    story += section(
        "11. Architecture Notes",
        [
            "Routing centralized in lib/core/routing/app_router.dart.",
            "Theme and typography centralized under lib/core/theme/.",
            "Feature-first structure use kora hoyeche, so auth, farmer, buyer, admin, support আলাদা folder-e maintain hoy.",
            "Shared widgets like buttons, cards, banners, and headers reuse kora hoyeche to keep UI consistent.",
            "Riverpod providers keep repository and service layer loosely coupled.",
        ],
        styles,
    )

    story += section(
        "12. Security and Control",
        [
            "Firestore rules role-aware, so user-er own data ar role-specific data protect kora hoy.",
            "Admin-only areas direct access theke protected.",
            "NID verification and support chat user state follow kore secure access maintain kore.",
            "Web app e auth redirect and shell routes user ke proper workspace e niye jay.",
        ],
        styles,
    )

    story += section(
        "13. Testing, Deployment, and Demo Readiness",
        [
            "Project build target Flutter web + mobile.",
            "Local tests green thaka maintain kora hoyeche, and web build Firebase Hosting-e deploy kora hoyeche.",
            "Payment flow demo-oriented, real payment gateway integrate kora hoyni; ei point viva-te স্পষ্ট bhabe bolle trust build hoy.",
            "Welcome page, landing page, role shells, and admin flows demo presentation-er jonno polish kora hoyeche.",
        ],
        styles,
    )

    story += section(
        "14. Limitations and Future Improvements",
        bullet_paragraphs(
            [
                "Real payment gateway integration",
                "Advanced analytics dashboard",
                "SMS-based OTP / KYC extensions",
                "Geo-based market intelligence",
                "Auction / bidding system",
                "More granular support SLA and ticketing",
                "Offline-first caching for low-connectivity areas",
            ],
            styles,
        ),
        styles,
    )

    story.append(PageBreak())
    story.append(P("15. Possible Viva Questions and Answers", styles["Section"]))
    story.append(P("Below questions are written in a viva-friendly way so the panel can quickly test the understanding of the project.", styles["BNBody"]))
    story.append(Spacer(1, 2 * mm))

    qa_pairs = [
        ("প্রশ্ন ১: ShuddhoMullo project er main problem statement ki?",
         "উত্তর: Farmer-er fair price transparency and settlement confusion solve kora ei project-er main problem statement."),
        ("প্রশ্ন ২: Keno Flutter use korlen?",
         "উত্তর: Flutter diye ek codebase e mobile and web dui platform cover kora jay, UI consistent thake, ar rapid demo possible hoy."),
        ("প্রশ্ন ৩: Keno Firebase use korlen?",
         "উত্তর: Firebase Auth, Firestore, Storage, Messaging, ebong Hosting ek jaygay paoya jay, tai backend complexity kom hoy."),
        ("প্রশ্ন ৪: Riverpod er role ki?",
         "উত্তর: State management, dependency injection, and service wiring সহজ করে. Testability-o better hoy."),
        ("প্রশ্ন ৫: go_router keno use kora holo?",
         "উত্তর: Role-aware routing, shell route, and redirect logic centralized rakhar jonno."),
        ("প্রশ্ন ৬: Welcome page er purpose ki?",
         "উত্তর: New user-ke system flow automatically bujhiye deya — Search Price, Compare Price, Report Overpricing, Admin Checks, Start Website."),
        ("প্রশ্ন ৭: Fair price calculate kora hoy kivabe?",
         "উত্তর: Production cost, land/crop data, and market price mile fair price range generate hoy. Algorithm ta configurable and thesis-focused."),
        ("প্রশ্ন ৮: Platform margin ki?",
         "উত্তর: Buyer final price er moddhe ekta small service/profit margin add hoy, jeta platform retain kore settlement process maintain kore."),
        ("প্রশ্ন ৯: Buyer keno final price dekhe?",
         "উত্তর: Buyer ke transparent cost dekhanor jonno. এতে trust barে and negotiation confusion komে."),
        ("প্রশ্ন ১০: Admin ki ki kore?",
         "উত্তর: NID verify kore, listings moderate kore, support monitor kore, user status update kore, transaction flow supervise kore."),
        ("প্রশ্ন ১১: NID verification keno important?",
         "উত্তর: Fake profile, fraud, and trust issue komanor jonno NID verification important."),
        ("প্রশ্ন ১২: Support chat er role ki?",
         "উত্তর: Farmer, buyer, and admin-er moddhe help-service communication channel provide kore."),
        ("প্রশ্ন ১৩: Notifications keno দরকার?",
         "উত্তর: Order update, NID decision, support reply, and admin actions user ke instant update korte."),
        ("প্রশ্ন ১৪: Real payment gateway ase naki?",
         "উত্তর: Demo flow use kora hoyeche; real payment gateway integrate kora hoyni. Thesis presentation-friendly flow maintain kora hoyeche."),
        ("প্রশ্ন ১৫: Firestore data model keno chosen?",
         "উত্তর: Real-time sync, schema flexibility, and Firebase ecosystem integration er jonno."),
        ("প্রশ্ন ১৬: Farmer ar buyer er data separate keno?",
         "উত্তর: Role-based permissions and UI state clean rakhar jonno separate profile mirror maintain kora hoy."),
        ("প্রশ্ন ১৭: Data security kivabe manage kora hoy?",
         "উত্তর: Firestore rules, route redirects, and role checks diye access control kora hoy."),
        ("প্রশ্ন ১৮: Project e Bangla UI keno?",
         "উত্তর: Local users, especially farmers, er jonno Bangla interface more usable and intuitive."),
        ("প্রশ্ন ১৯: Land unit akare input keno bad diye শতক/কাঠা/বিঘা add kora holo?",
         "উত্তর: Farmer der practical comfort er jonno. E units local context-e beshi natural."),
        ("প্রশ্ন ২০: Buyer's side e marketplace browse kora ki bhabe কাজ করে?",
         "উত্তর: Buyer crop cards, market comparison, detail view, and order flow diye listing evaluate kore."),
        ("প্রশ্ন ২১: Why admin approval loop important?",
         "উত্তর: Human oversight ensures suspicious entries, wrong NID, and overpricing reports properly reviewed hoy."),
        ("প্রশ্ন ২২: Welcome flow keno text-only kora holo?",
         "উত্তর: Load lightweight, no image dependency, and system flow explanatory content focus kora hoyeche."),
        ("প্রশ্ন ২৩: User role select korar por ki hoy?",
         "উত্তর: App role-wise dashboard e redirect hoy — farmer, buyer, naki admin."),
        ("প্রশ্ন ২৪: Apps / web duita keno support korlen?",
         "উত্তর: Mobile farmer use-case and web-based admin/demo presentation dui ta use-case cover korar jonno."),
        ("প্রশ্ন ২৫: E project-er research value ki?",
         "উত্তর: Farmer fair pricing, transparency, settlement structure, and digital trust workflow niye practical thesis value ache."),
    ]

    for q, a in qa_pairs:
        story.append(P(f"<b>{q}</b>", styles["BNBody"]))
        story.append(P(a, styles["BNBody"]))
        story.append(Spacer(1, 1.5 * mm))

    story.append(Spacer(1, 4 * mm))
    story.append(P("Closing Note", styles["SubSection"]))
    story.append(
        P(
            "Ei document ta thesis viva / final presentation-er supporting brief hishebe use kora jabe. "
            "Ami emphasize korbo je project-ta demo-oriented, but the architecture and flow are production-style thinking follow kore.",
            styles["BNBody"],
        )
    )
    story.append(P("Generated documentation for ShuddhoMullo final-year project", styles["CenterSmall"]))

    return story


def main():
    register_fonts()
    styles = make_styles()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc = SimpleDocTemplate(
        str(OUT),
        pagesize=A4,
        leftMargin=16 * mm,
        rightMargin=16 * mm,
        topMargin=16 * mm,
        bottomMargin=18 * mm,
        title="ShuddhoMullo Final Project Documentation",
        author="Codex",
        subject="Final year project documentation and viva Q&A",
    )
    story = build_story(styles)
    doc.build(story, onFirstPage=footer, onLaterPages=footer)
    print(f"Wrote {OUT}")


if __name__ == "__main__":
    main()
