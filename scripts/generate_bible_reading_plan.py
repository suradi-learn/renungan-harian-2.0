import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DB_PATH = ROOT / "assets/database/alkitab_ayt.db"
OUTPUT_PATH = ROOT / "assets/database/bible_reading_plan.json"

TOTAL_DAYS = 365
NT_DAYS = 260


def load_chapters():
    connection = sqlite3.connect(DB_PATH)

    try:
        rows = connection.execute("""
            SELECT book, chapter, COUNT(*) AS verses
            FROM bible_verses
            GROUP BY book, chapter
            ORDER BY book, chapter
        """).fetchall()
    finally:
        connection.close()

    old_testament = []
    new_testament = []

    for book, chapter, verses in rows:
        item = {
            "book": book,
            "chapter": chapter,
            "verses": verses,
        }

        if book <= 39:
            old_testament.append(item)
        else:
            new_testament.append(item)

    return old_testament, new_testament


def distribute_chapters(chapters, total_days):
    """
    Membagi pasal secara berurutan dengan mempertimbangkan
    jumlah ayat dan memastikan setiap hari mendapat bacaan.
    """
    total_verses = sum(item["verses"] for item in chapters)
    groups = []

    index = 0
    remaining_verses = total_verses

    for day in range(total_days):
        remaining_days = total_days - day
        remaining_chapters = len(chapters) - index

        if remaining_chapters < remaining_days:
            raise ValueError("Jumlah pasal tidak mencukupi.")

        target = remaining_verses / remaining_days

        group = []
        group_verses = 0

        while index < len(chapters):
            chapters_after = len(chapters) - (index + 1)

            # Sisakan minimal satu pasal untuk setiap hari berikutnya.
            if group and chapters_after < remaining_days - 1:
                break

            next_item = chapters[index]
            next_verses = next_item["verses"]

            if group:
                current_difference = abs(target - group_verses)
                next_difference = abs(
                    target - (group_verses + next_verses)
                )

                if next_difference > current_difference:
                    break

            group.append(next_item)
            group_verses += next_verses
            index += 1

        if not group:
            raise ValueError(f"Hari {day + 1} tidak memiliki bacaan.")

        groups.append(group)
        remaining_verses -= group_verses

    if index != len(chapters):
        raise ValueError("Masih ada pasal yang belum dialokasikan.")

    return groups


def validate_plan(plan, old_testament, new_testament):
    if len(plan) != TOTAL_DAYS:
        raise ValueError("Jumlah hari harus 365.")

    actual_ot = []
    actual_nt = []

    for day in plan:
        day_number = day["day"]

        if not day["old_testament"]:
            raise ValueError(
                f"Hari {day_number} tidak memiliki bacaan PL."
            )

        if day_number <= NT_DAYS and not day["new_testament"]:
            raise ValueError(
                f"Hari {day_number} tidak memiliki bacaan PB."
            )

        if day_number > NT_DAYS and day["new_testament"]:
            raise ValueError(
                f"Hari {day_number} seharusnya hanya memiliki PL."
            )

        actual_ot.extend(
            (item["book"], item["chapter"])
            for item in day["old_testament"]
        )

        actual_nt.extend(
            (item["book"], item["chapter"])
            for item in day["new_testament"]
        )

    expected_ot = [
        (item["book"], item["chapter"])
        for item in old_testament
    ]

    expected_nt = [
        (item["book"], item["chapter"])
        for item in new_testament
    ]

    if actual_ot != expected_ot:
        raise ValueError(
            "Urutan atau kelengkapan pasal PL tidak sesuai."
        )

    if actual_nt != expected_nt:
        raise ValueError(
            "Urutan atau kelengkapan pasal PB tidak sesuai."
        )

    print("VALIDASI BERHASIL")
    print(f"Total hari: {len(plan)}")
    print(f"Total pasal PL: {len(actual_ot)}")
    print(f"Total pasal PB: {len(actual_nt)}")
    print(f"Total pasal: {len(actual_ot) + len(actual_nt)}")


def main():
    old_testament, new_testament = load_chapters()

    ot_groups = distribute_chapters(
        old_testament,
        TOTAL_DAYS,
    )

    nt_groups = distribute_chapters(
        new_testament,
        NT_DAYS,
    )

    plan = []

    for index in range(TOTAL_DAYS):
        ot_readings = ot_groups[index]

        nt_readings = (
            nt_groups[index]
            if index < NT_DAYS
            else []
        )

        total_verses = sum(
            item["verses"]
            for item in ot_readings + nt_readings
        )

        plan.append({
            "day": index + 1,
            "old_testament": ot_readings,
            "new_testament": nt_readings,
            "total_verses": total_verses,
        })

    validate_plan(
        plan,
        old_testament,
        new_testament,
    )

    OUTPUT_PATH.write_text(
        json.dumps(
            plan,
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )

    print(f"\nFile berhasil dibuat:")
    print(OUTPUT_PATH)

    verse_counts = [
        day["total_verses"]
        for day in plan
    ]

    print("\nSTATISTIK BACAAN")
    print(f"Minimum ayat/hari: {min(verse_counts)}")
    print(f"Maksimum ayat/hari: {max(verse_counts)}")
    print(
        f"Rata-rata ayat/hari: "
        f"{sum(verse_counts) / TOTAL_DAYS:.2f}"
    )


if __name__ == "__main__":
    main()