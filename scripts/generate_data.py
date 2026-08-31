"""
Generate synthetic dataset for the Nusantara Life Assurance (NLA) Snowflake ML & AI HoL.

All data is 100% synthetic. Seeded for reproducibility.

Run:
    uv run --with pandas --with pyarrow --with numpy scripts/generate_data.py
"""

from __future__ import annotations

import os
from datetime import date

import numpy as np
import pandas as pd

SEED = 42
rng = np.random.default_rng(SEED)

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
os.makedirs(OUT_DIR, exist_ok=True)

N_CUSTOMERS = 20_000
N_POLICIES = 30_000
N_AGENTS = 800

# Data as-of date. Label LAPSED_NEXT_12M is defined relative to OBSERVATION_DATE.
AS_OF = pd.Timestamp("2026-06-30")

# ---------------------------------------------------------------------------
# Reference data
# ---------------------------------------------------------------------------

PRODUCTS = pd.DataFrame(
    [
        # code, name, family, currency, min_term, base_load, is_ul
        ("NLA-UL01", "Nusantara Prima Investa", "UNIT_LINK", "IDR", 10, 1.00, True),
        ("NLA-UL02", "Nusantara Maxi Invest Plus", "UNIT_LINK", "IDR", 10, 1.10, True),
        ("NLA-EN01", "Nusantara Sejahtera Endowment", "ENDOWMENT", "IDR", 15, 0.85, False),
        ("NLA-EN02", "Nusantara Edukasi Berencana", "ENDOWMENT", "IDR", 18, 0.80, False),
        ("NLA-TL01", "Nusantara Proteksi Term Life", "TERM_LIFE", "IDR", 5, 0.70, False),
        ("NLA-TL02", "Nusantara Kredit Protection", "TERM_LIFE", "IDR", 3, 0.65, False),
        ("NLA-HR01", "Nusantara Sehat Rider", "HEALTH_RIDER", "IDR", 1, 0.95, False),
        ("NLA-CI01", "Nusantara Critical Care 100", "CI_RIDER", "IDR", 10, 1.05, False),
    ],
    columns=[
        "PRODUCT_CODE",
        "PRODUCT_NAME",
        "PRODUCT_FAMILY",
        "CURRENCY",
        "MIN_TERM_YEARS",
        "PRICING_LOAD_FACTOR",
        "IS_UNIT_LINKED",
    ],
)

PROVINCES = [
    ("DKI Jakarta", ["Jakarta Selatan", "Jakarta Pusat", "Jakarta Barat", "Jakarta Timur", "Jakarta Utara"], 0.24),
    ("Jawa Barat", ["Bandung", "Bekasi", "Bogor", "Depok", "Cimahi"], 0.19),
    ("Jawa Timur", ["Surabaya", "Malang", "Sidoarjo", "Kediri"], 0.13),
    ("Jawa Tengah", ["Semarang", "Solo", "Magelang"], 0.10),
    ("Banten", ["Tangerang", "Serang", "Cilegon"], 0.08),
    ("Bali", ["Denpasar", "Badung"], 0.05),
    ("Sumatera Utara", ["Medan", "Binjai"], 0.06),
    ("Sumatera Selatan", ["Palembang"], 0.04),
    ("Sulawesi Selatan", ["Makassar"], 0.05),
    ("Kalimantan Timur", ["Balikpapan", "Samarinda"], 0.03),
    ("Riau", ["Pekanbaru"], 0.03),
]

OCCUPATION_CLASSES = ["CLASS_1_OFFICE", "CLASS_2_LIGHT_FIELD", "CLASS_3_FIELD", "CLASS_4_HAZARDOUS"]
OCCUPATION_TITLES = {
    "CLASS_1_OFFICE": ["Karyawan Swasta", "PNS", "Bankir", "Guru", "Akuntan", "Dokter"],
    "CLASS_2_LIGHT_FIELD": ["Sales Representative", "Teknisi", "Supervisor Produksi", "Wiraswasta"],
    "CLASS_3_FIELD": ["Kontraktor", "Petani", "Nelayan", "Driver Logistik"],
    "CLASS_4_HAZARDOUS": ["Pekerja Tambang", "Pekerja Rig", "Petugas Ketinggian"],
}
INCOME_BANDS = ["<5jt", "5-10jt", "10-20jt", "20-50jt", ">50jt"]
INCOME_MIDPOINT = {"<5jt": 4e6, "5-10jt": 7.5e6, "10-20jt": 15e6, "20-50jt": 32e6, ">50jt": 75e6}

FIRST_M = ["Budi", "Agus", "Andi", "Rizky", "Dimas", "Hendra", "Fajar", "Bayu", "Yusuf", "Arif", "Eko", "Wahyu"]
FIRST_F = ["Siti", "Dewi", "Ayu", "Rina", "Putri", "Maya", "Ratna", "Indah", "Lestari", "Anisa", "Fitri", "Sari"]
LAST = ["Santoso", "Wijaya", "Pratama", "Nugroho", "Halim", "Siregar", "Simatupang", "Kusuma",
        "Hartono", "Setiawan", "Rahmawati", "Permana", "Gunawan", "Utami", "Saputra", "Maulana"]

CHANNELS = ["BANCA_BRANCH", "TELEMARKETING", "DIGITAL"]
PAYMENT_MODES = ["MONTHLY", "QUARTERLY", "SEMI_ANNUAL", "ANNUAL"]
MODE_PER_YEAR = {"MONTHLY": 12, "QUARTERLY": 4, "SEMI_ANNUAL": 2, "ANNUAL": 1}
PAYMENT_METHODS = ["AUTODEBIT_SAVINGS", "AUTODEBIT_CARD", "VIRTUAL_ACCOUNT", "COUNTER_TELLER"]


def sigmoid(x: np.ndarray) -> np.ndarray:
    return 1.0 / (1.0 + np.exp(-x))


def inject_missing(series: pd.Series, frac: float) -> pd.Series:
    """Blank out a fraction of values so the lab has real missing-value handling to do."""
    mask = rng.random(len(series)) < frac
    out = series.copy()
    out[mask] = None
    return out


# ---------------------------------------------------------------------------
# AGENTS
# ---------------------------------------------------------------------------
def build_agents() -> pd.DataFrame:
    prov_names = [p[0] for p in PROVINCES]
    prov_w = np.array([p[2] for p in PROVINCES], dtype=float)
    prov_w /= prov_w.sum()

    prov = rng.choice(prov_names, size=N_AGENTS, p=prov_w)
    city = [rng.choice([c for c in dict((p[0], p[1]) for p in PROVINCES)[pv]]) for pv in prov]
    channel = rng.choice(CHANNELS, size=N_AGENTS, p=[0.62, 0.26, 0.12])

    tenure = np.clip(rng.gamma(shape=2.2, scale=2.4, size=N_AGENTS), 0.2, 22).round(1)
    return pd.DataFrame(
        {
            "AGENT_ID": [f"AG{100000 + i}" for i in range(N_AGENTS)],
            "AGENT_NAME": [
                f"{rng.choice(FIRST_M if rng.random() < 0.5 else FIRST_F)} {rng.choice(LAST)}"
                for _ in range(N_AGENTS)
            ],
            "PRIMARY_CHANNEL": channel,
            "BANK_BRANCH_CODE": [f"BR{rng.integers(1000, 9999)}" for _ in range(N_AGENTS)],
            "BRANCH_CITY": city,
            "BRANCH_PROVINCE": prov,
            "AGENT_TENURE_YEARS": tenure,
            "IS_CERTIFIED_AAJI": rng.random(N_AGENTS) < 0.93,
            "PERFORMANCE_TIER": rng.choice(["PLATINUM", "GOLD", "SILVER", "BRONZE"],
                                           size=N_AGENTS, p=[0.08, 0.22, 0.42, 0.28]),
        }
    )


# ---------------------------------------------------------------------------
# CUSTOMERS
# ---------------------------------------------------------------------------
def build_customers() -> pd.DataFrame:
    prov_names = [p[0] for p in PROVINCES]
    prov_city = dict((p[0], p[1]) for p in PROVINCES)
    prov_w = np.array([p[2] for p in PROVINCES], dtype=float)
    prov_w /= prov_w.sum()

    prov = rng.choice(prov_names, size=N_CUSTOMERS, p=prov_w)
    city = [rng.choice(prov_city[pv]) for pv in prov]

    gender = rng.choice(["M", "F"], size=N_CUSTOMERS, p=[0.52, 0.48])
    # Age skewed to working age 25-55
    age = np.clip(rng.normal(41, 11, N_CUSTOMERS), 19, 74).astype(int)
    dob = [(AS_OF - pd.Timedelta(days=int(a * 365.25 + rng.integers(0, 365)))).date() for a in age]

    occ_class = rng.choice(OCCUPATION_CLASSES, size=N_CUSTOMERS, p=[0.58, 0.24, 0.13, 0.05])
    occ_title = [rng.choice(OCCUPATION_TITLES[c]) for c in occ_class]

    # Income correlates with age and occupation class
    income_score = (age - 20) / 40 + np.where(occ_class == "CLASS_1_OFFICE", 0.45, 0.0) + rng.normal(0, 0.4, N_CUSTOMERS)
    income_band = pd.cut(income_score, bins=[-9, 0.15, 0.5, 0.85, 1.25, 9], labels=INCOME_BANDS).astype(str)

    names = []
    for g in gender:
        first = rng.choice(FIRST_M) if g == "M" else rng.choice(FIRST_F)
        names.append(f"{first} {rng.choice(LAST)}")

    df = pd.DataFrame(
        {
            "CUSTOMER_ID": [f"CUS{500000 + i}" for i in range(N_CUSTOMERS)],
            "CUSTOMER_NAME": names,
            "DATE_OF_BIRTH": dob,
            "AGE": age,
            "GENDER": gender,
            "MARITAL_STATUS": rng.choice(["SINGLE", "MARRIED", "DIVORCED", "WIDOWED"],
                                         size=N_CUSTOMERS, p=[0.26, 0.63, 0.07, 0.04]),
            "NUM_DEPENDENTS": rng.choice([0, 1, 2, 3, 4], size=N_CUSTOMERS, p=[0.22, 0.24, 0.31, 0.16, 0.07]),
            "OCCUPATION_CLASS": occ_class,
            "OCCUPATION_TITLE": occ_title,
            "INCOME_BAND": income_band,
            "MONTHLY_INCOME_EST": [INCOME_MIDPOINT[b] * rng.uniform(0.8, 1.25) for b in income_band],
            "CITY": city,
            "PROVINCE": prov,
            "BANK_RELATIONSHIP_YEARS": np.clip(rng.gamma(2.5, 2.6, N_CUSTOMERS), 0.1, 30).round(1),
            "BANK_SEGMENT": rng.choice(["MASS", "MASS_AFFLUENT", "PRIORITY", "PRIVATE"],
                                       size=N_CUSTOMERS, p=[0.52, 0.31, 0.14, 0.03]),
            "EMAIL_OPT_IN": rng.random(N_CUSTOMERS) < 0.71,
            "IS_SMOKER": rng.random(N_CUSTOMERS) < 0.28,
        }
    )
    df["MONTHLY_INCOME_EST"] = df["MONTHLY_INCOME_EST"].round(0)
    # Realistic gaps in self-reported fields
    df["OCCUPATION_TITLE"] = inject_missing(df["OCCUPATION_TITLE"], 0.04)
    df["NUM_DEPENDENTS"] = df["NUM_DEPENDENTS"].astype("float")
    df["NUM_DEPENDENTS"] = inject_missing(df["NUM_DEPENDENTS"], 0.03)
    return df


# ---------------------------------------------------------------------------
# POLICIES  (carries the ML1 label)
# ---------------------------------------------------------------------------
def build_policies(customers: pd.DataFrame, agents: pd.DataFrame) -> pd.DataFrame:
    n = N_POLICIES
    cust_idx = rng.integers(0, len(customers), size=n)
    cust = customers.iloc[cust_idx].reset_index(drop=True)

    channel = rng.choice(CHANNELS, size=n, p=[0.60, 0.27, 0.13])
    # Match agent channel where possible
    agent_by_channel = {c: agents.loc[agents["PRIMARY_CHANNEL"] == c, "AGENT_ID"].to_numpy() for c in CHANNELS}
    agent_id = np.array([rng.choice(agent_by_channel[c]) for c in channel])

    prod_w = np.array([0.22, 0.14, 0.16, 0.11, 0.13, 0.09, 0.09, 0.06])
    prod_w /= prod_w.sum()
    product_code = rng.choice(PRODUCTS["PRODUCT_CODE"].to_numpy(), size=n, p=prod_w)
    prod_lookup = PRODUCTS.set_index("PRODUCT_CODE")

    # Issue dates spread over ~8 years, more recent years heavier
    years_back = np.clip(rng.gamma(2.0, 1.7, n), 0.08, 8.0)
    issue_date = np.array([AS_OF - pd.Timedelta(days=float(y * 365.25)) for y in years_back])

    min_term = prod_lookup.loc[product_code, "MIN_TERM_YEARS"].to_numpy()
    term_years = (min_term + rng.integers(0, 8, n)).astype(int)

    # Sum assured driven by income
    income = cust["MONTHLY_INCOME_EST"].to_numpy()
    sa_multiple = np.clip(rng.normal(48, 18, n), 8, 140)
    sum_assured = np.round(income * sa_multiple / 1e6) * 1e6
    sum_assured = np.clip(sum_assured, 25e6, 6e9)

    load = prod_lookup.loc[product_code, "PRICING_LOAD_FACTOR"].to_numpy()
    age_at_issue = (cust["AGE"].to_numpy() - years_back).astype(int)
    age_factor = 0.6 + (age_at_issue - 20) * 0.032
    smoker_factor = np.where(cust["IS_SMOKER"].to_numpy(), 1.22, 1.0)
    annual_premium = np.round(sum_assured * 0.011 * load * age_factor * smoker_factor / 1000) * 1000
    annual_premium = np.clip(annual_premium, 900_000, 320_000_000)

    payment_mode = rng.choice(PAYMENT_MODES, size=n, p=[0.47, 0.19, 0.11, 0.23])
    payment_method = rng.choice(PAYMENT_METHODS, size=n, p=[0.44, 0.16, 0.27, 0.13])
    rider_count = rng.choice([0, 1, 2, 3], size=n, p=[0.41, 0.34, 0.19, 0.06])

    premium_to_income = annual_premium / (income * 12.0)
    policy_year = np.floor(years_back).astype(int) + 1

    df = pd.DataFrame(
        {
            "POLICY_ID": [f"POL{2000000 + i}" for i in range(n)],
            "CUSTOMER_ID": cust["CUSTOMER_ID"].to_numpy(),
            "PRODUCT_CODE": product_code,
            "DISTRIBUTION_CHANNEL": channel,
            "AGENT_ID": agent_id,
            "ISSUE_DATE": [pd.Timestamp(d).date() for d in issue_date],
            "POLICY_TERM_YEARS": term_years,
            "SUM_ASSURED": sum_assured,
            "ANNUAL_PREMIUM": annual_premium,
            "PAYMENT_MODE": payment_mode,
            "PAYMENT_METHOD": payment_method,
            "RIDER_COUNT": rider_count,
            "AGE_AT_ISSUE": np.clip(age_at_issue, 18, 70),
            "PREMIUM_TO_INCOME_RATIO": premium_to_income.round(4),
            "POLICY_YEAR": policy_year,
        }
    )
    return df


# ---------------------------------------------------------------------------
# PREMIUM PAYMENTS  (source of behavioural features)
# ---------------------------------------------------------------------------
def build_payments(policies: pd.DataFrame) -> pd.DataFrame:
    """One row per billing instalment due up to AS_OF (capped at 24 most recent)."""
    rows_pol, rows_due, rows_seq = [], [], []
    rows_amt_due, rows_amt_paid, rows_paid_date, rows_late, rows_status, rows_method = [], [], [], [], [], []

    # Per-policy latent "payment discipline": lower = worse payer
    discipline = np.clip(rng.beta(5.0, 2.0, len(policies)), 0.05, 0.999)
    method = policies["PAYMENT_METHOD"].to_numpy()
    # Auto-debit customers are structurally more punctual
    discipline = np.clip(discipline + np.where(np.isin(method, ["AUTODEBIT_SAVINGS", "AUTODEBIT_CARD"]), 0.12, -0.06), 0.02, 0.999)

    issue = pd.to_datetime(policies["ISSUE_DATE"]).to_numpy()
    mode = policies["PAYMENT_MODE"].to_numpy()
    annual = policies["ANNUAL_PREMIUM"].to_numpy()
    pol_ids = policies["POLICY_ID"].to_numpy()

    MAX_INSTALMENTS = 24

    for i in range(len(policies)):
        per_year = MODE_PER_YEAR[mode[i]]
        months_step = 12 // per_year
        instalment = annual[i] / per_year

        due = pd.Timestamp(issue[i])
        all_dues = []
        while due <= AS_OF:
            all_dues.append(due)
            due = due + pd.DateOffset(months=months_step)

        if not all_dues:
            continue
        # Keep only the most recent instalments to control file size
        seq_offset = max(0, len(all_dues) - MAX_INSTALMENTS)
        kept = all_dues[seq_offset:]

        d = discipline[i]
        for j, due_dt in enumerate(kept):
            seq = seq_offset + j + 1
            # days late: mostly 0 for disciplined payers, heavy tail otherwise
            if rng.random() < d:
                days_late = int(max(0, rng.normal(1.5, 2.5)))
            else:
                days_late = int(np.clip(rng.gamma(2.4, 13.0), 1, 120))

            # Unpaid if extremely late and near the observation window
            unpaid = days_late > 45 and rng.random() < 0.55
            if unpaid:
                paid_dt = None
                amt_paid = 0.0
                status = "UNPAID"
                days_late_out = int((AS_OF - due_dt).days)
            else:
                paid_dt = (due_dt + pd.Timedelta(days=days_late)).date()
                amt_paid = float(round(instalment / 1000) * 1000)
                status = "PAID_ON_TIME" if days_late <= 5 else ("PAID_IN_GRACE" if days_late <= 45 else "PAID_LATE")
                days_late_out = days_late

            rows_pol.append(pol_ids[i])
            rows_seq.append(seq)
            rows_due.append(due_dt.date())
            rows_amt_due.append(float(round(instalment / 1000) * 1000))
            rows_amt_paid.append(amt_paid)
            rows_paid_date.append(paid_dt)
            rows_late.append(days_late_out)
            rows_status.append(status)
            rows_method.append(method[i])

    return pd.DataFrame(
        {
            "POLICY_ID": rows_pol,
            "INSTALMENT_SEQ": rows_seq,
            "DUE_DATE": rows_due,
            "PAID_DATE": rows_paid_date,
            "AMOUNT_DUE": rows_amt_due,
            "AMOUNT_PAID": rows_amt_paid,
            "DAYS_LATE": rows_late,
            "PAYMENT_STATUS": rows_status,
            "PAYMENT_METHOD": rows_method,
        }
    )


# ---------------------------------------------------------------------------
# CUSTOMER INTERACTIONS
# ---------------------------------------------------------------------------
INTERACTION_CATEGORIES = [
    "BILLING_INQUIRY",
    "SURRENDER_INQUIRY",
    "CLAIM_INQUIRY",
    "POLICY_CHANGE",
    "COMPLAINT_SERVICE",
    "COMPLAINT_MISSELLING",
    "GENERAL_INFO",
    "PREMIUM_HOLIDAY_REQUEST",
]


def build_interactions(policies: pd.DataFrame, payment_stress: pd.Series) -> pd.DataFrame:
    """Interactions per policy; stressed policies raise surrender/billing inquiries."""
    n_pol = len(policies)
    stress = payment_stress.reindex(policies["POLICY_ID"]).fillna(0.0).to_numpy()

    lam = 0.7 + 2.6 * stress
    counts = rng.poisson(lam)
    total = int(counts.sum())

    pol_ids = np.repeat(policies["POLICY_ID"].to_numpy(), counts)
    cust_ids = np.repeat(policies["CUSTOMER_ID"].to_numpy(), counts)
    stress_rep = np.repeat(stress, counts)

    # Stressed customers skew toward surrender / billing / premium holiday
    base_p = np.array([0.19, 0.05, 0.13, 0.11, 0.13, 0.04, 0.31, 0.04])
    stressed_p = np.array([0.26, 0.24, 0.08, 0.06, 0.13, 0.06, 0.09, 0.08])

    cats = np.empty(total, dtype=object)
    for k in range(total):
        p = base_p * (1 - stress_rep[k]) + stressed_p * stress_rep[k]
        p = p / p.sum()
        cats[k] = rng.choice(INTERACTION_CATEGORIES, p=p)

    days_ago = rng.integers(1, 730, total)
    interaction_date = [(AS_OF - pd.Timedelta(days=int(d))).date() for d in days_ago]

    sentiment = np.clip(rng.normal(0.25 - 0.65 * stress_rep, 0.35), -1, 1).round(3)
    resolved = rng.random(total) < (0.90 - 0.20 * stress_rep)

    return pd.DataFrame(
        {
            "INTERACTION_ID": [f"INT{9000000 + i}" for i in range(total)],
            "POLICY_ID": pol_ids,
            "CUSTOMER_ID": cust_ids,
            "INTERACTION_DATE": interaction_date,
            "CHANNEL": rng.choice(["CALL_CENTER", "WHATSAPP", "EMAIL", "BRANCH_VISIT", "MOBILE_APP"],
                                  size=total, p=[0.41, 0.22, 0.14, 0.11, 0.12]),
            "CATEGORY": cats,
            "SENTIMENT_SCORE": sentiment,
            "HANDLING_MINUTES": np.clip(rng.gamma(2.3, 4.0, total), 0.5, 90).round(1),
            "IS_RESOLVED": resolved,
        }
    )


# ---------------------------------------------------------------------------
# CLAIMS  (carries the ML2 label: INCURRED_AMOUNT)
# ---------------------------------------------------------------------------
CLAIM_TYPES = ["HOSPITAL", "SURGERY", "CRITICAL_ILLNESS", "DEATH", "ACCIDENT"]
DIAGNOSIS_GROUPS = {
    "HOSPITAL": ["DENGUE_FEVER", "TYPHOID", "RESPIRATORY_INFECTION", "GASTROENTERITIS", "COVID_RELATED", "MATERNITY"],
    "SURGERY": ["APPENDECTOMY", "CARDIAC_SURGERY", "ORTHOPEDIC_SURGERY", "CATARACT", "HERNIA_REPAIR"],
    "CRITICAL_ILLNESS": ["CANCER", "STROKE", "MYOCARDIAL_INFARCTION", "RENAL_FAILURE", "ORGAN_TRANSPLANT"],
    "DEATH": ["NATURAL_CAUSE", "ILLNESS_RELATED", "ACCIDENT_RELATED"],
    "ACCIDENT": ["FRACTURE", "BURN", "TRAFFIC_ACCIDENT", "WORKPLACE_INJURY"],
}
HOSPITAL_TIERS = ["TIER_1_PREMIUM", "TIER_2_PRIVATE", "TIER_3_GENERAL", "TIER_4_REGIONAL"]
TIER_COST_FACTOR = {"TIER_1_PREMIUM": 2.35, "TIER_2_PRIVATE": 1.55, "TIER_3_GENERAL": 1.0, "TIER_4_REGIONAL": 0.72}
DIAG_BASE_COST = {
    "DENGUE_FEVER": 12e6, "TYPHOID": 9e6, "RESPIRATORY_INFECTION": 11e6, "GASTROENTERITIS": 8e6,
    "COVID_RELATED": 26e6, "MATERNITY": 22e6,
    "APPENDECTOMY": 34e6, "CARDIAC_SURGERY": 235e6, "ORTHOPEDIC_SURGERY": 118e6,
    "CATARACT": 27e6, "HERNIA_REPAIR": 42e6,
    "CANCER": 320e6, "STROKE": 195e6, "MYOCARDIAL_INFARCTION": 210e6,
    "RENAL_FAILURE": 165e6, "ORGAN_TRANSPLANT": 640e6,
    "NATURAL_CAUSE": 0.0, "ILLNESS_RELATED": 0.0, "ACCIDENT_RELATED": 0.0,
    "FRACTURE": 38e6, "BURN": 62e6, "TRAFFIC_ACCIDENT": 74e6, "WORKPLACE_INJURY": 48e6,
}


def build_claims(policies: pd.DataFrame, customers: pd.DataFrame) -> pd.DataFrame:
    cust_lookup = customers.set_index("CUSTOMER_ID")

    # Claim propensity: riders, age, occupation class
    age = policies["AGE_AT_ISSUE"].to_numpy() + policies["POLICY_YEAR"].to_numpy()
    riders = policies["RIDER_COUNT"].to_numpy()
    occ = cust_lookup.loc[policies["CUSTOMER_ID"], "OCCUPATION_CLASS"].to_numpy()
    occ_risk = np.select(
        [occ == "CLASS_1_OFFICE", occ == "CLASS_2_LIGHT_FIELD", occ == "CLASS_3_FIELD"],
        [0.0, 0.25, 0.5], default=0.9)

    p_claim = sigmoid(-2.72 + 0.030 * (age - 40) + 0.30 * riders + 0.40 * occ_risk
                      + 0.11 * policies["POLICY_YEAR"].to_numpy())
    has_claim = rng.random(len(policies)) < p_claim
    idx = np.flatnonzero(has_claim)

    recs = []
    for k, i in enumerate(idx):
        pol = policies.iloc[i]
        cust = cust_lookup.loc[pol["CUSTOMER_ID"]]
        n_claims = 1 + int(rng.random() < 0.22) + int(rng.random() < 0.06)

        for c in range(n_claims):
            has_health_rider = pol["RIDER_COUNT"] > 0
            # Death is rare relative to health/accident claims; keeping it rare is
            # what makes the portfolio claim ratio realistic, because a death claim
            # pays the full sum assured.
            if has_health_rider:
                ctype = rng.choice(CLAIM_TYPES, p=[0.47, 0.22, 0.15, 0.03, 0.13])
            else:
                ctype = rng.choice(CLAIM_TYPES, p=[0.34, 0.20, 0.20, 0.06, 0.20])

            diag = rng.choice(DIAGNOSIS_GROUPS[ctype])
            tier = rng.choice(HOSPITAL_TIERS, p=[0.14, 0.31, 0.36, 0.19]) if ctype != "DEATH" else None

            issue_ts = pd.Timestamp(pol["ISSUE_DATE"])
            span_days = max(30, int((AS_OF - issue_ts).days))
            notif = issue_ts + pd.Timedelta(days=int(rng.integers(20, span_days + 1)))
            months_since_issue = (notif - issue_ts).days / 30.44

            if ctype == "DEATH":
                los = 0
                incurred = float(pol["SUM_ASSURED"]) * (1.0 if diag != "ACCIDENT_RELATED" else 2.0)
                incurred = min(incurred, 8e9)
            else:
                los = int(np.clip(rng.gamma(2.0, 2.2), 0, 40)) if ctype in ("HOSPITAL", "SURGERY", "ACCIDENT") else int(np.clip(rng.gamma(2.6, 3.2), 0, 60))
                base = DIAG_BASE_COST[diag] * 0.78
                tier_f = TIER_COST_FACTOR[tier]
                age_f = 1.0 + 0.011 * max(0, int(cust["AGE"]) - 40)
                smoke_f = 1.13 if bool(cust["IS_SMOKER"]) else 1.0
                los_f = 1.0 + 0.085 * los
                noise = float(rng.lognormal(0.0, 0.28))
                incurred = base * tier_f * age_f * smoke_f * los_f * noise
                # Benefit cap: health and CI benefits are capped well below the
                # death benefit, which is what keeps severity plausible.
                incurred = min(incurred, float(pol["SUM_ASSURED"]) * 0.45)

            incurred = float(round(incurred / 1000) * 1000)

            # Decision: early claims and exclusions get declined more often
            p_decline = 0.05 + (0.30 if months_since_issue < 12 and ctype == "CRITICAL_ILLNESS" else 0.0) \
                             + (0.10 if months_since_issue < 3 else 0.0)
            r = rng.random()
            if r < p_decline:
                decision, settled, paid = "DECLINED", None, 0.0
            elif r < p_decline + 0.09:
                decision, settled, paid = "PENDING", None, 0.0
            else:
                decision = "APPROVED"
                sla = int(np.clip(rng.gamma(2.4, 4.5), 1, 60))
                settled = (notif + pd.Timedelta(days=sla)).date()
                paid = float(round(incurred * rng.uniform(0.86, 1.0) / 1000) * 1000)

            recs.append(
                {
                    "CLAIM_ID": f"CLM{7000000 + len(recs)}",
                    "POLICY_ID": pol["POLICY_ID"],
                    "CUSTOMER_ID": pol["CUSTOMER_ID"],
                    "CLAIM_TYPE": ctype,
                    "DIAGNOSIS_GROUP": diag,
                    "NOTIFICATION_DATE": notif.date(),
                    "SETTLEMENT_DATE": settled,
                    "HOSPITAL_TIER": tier,
                    "LENGTH_OF_STAY_DAYS": los,
                    "MONTHS_SINCE_ISSUE": round(months_since_issue, 1),
                    "CLAIM_DECISION": decision,
                    "INCURRED_AMOUNT": incurred,
                    "PAID_AMOUNT": paid,
                    "IS_CASHLESS": bool(rng.random() < 0.58) if ctype != "DEATH" else False,
                }
            )

    return pd.DataFrame(recs)


# ---------------------------------------------------------------------------
# LAPSE LABEL + POLICY STATUS
# ---------------------------------------------------------------------------
def apply_lapse_label(policies: pd.DataFrame, payments: pd.DataFrame, interactions: pd.DataFrame) -> pd.DataFrame:
    """Label LAPSED_NEXT_12M using drivers a real actuary would recognise."""
    # Recent (last 12 months) payment behaviour
    pay = payments.copy()
    pay["DUE_DATE"] = pd.to_datetime(pay["DUE_DATE"])
    recent = pay[pay["DUE_DATE"] >= AS_OF - pd.Timedelta(days=365)]

    agg = recent.groupby("POLICY_ID").agg(
        AVG_DAYS_LATE=("DAYS_LATE", "mean"),
        MAX_DAYS_LATE=("DAYS_LATE", "max"),
        N_UNPAID=("PAYMENT_STATUS", lambda s: int((s == "UNPAID").sum())),
        N_GRACE=("PAYMENT_STATUS", lambda s: int((s == "PAID_IN_GRACE").sum())),
        N_DUE=("PAYMENT_STATUS", "size"),
    )

    inter = interactions.copy()
    surrender = inter[inter["CATEGORY"].isin(["SURRENDER_INQUIRY", "PREMIUM_HOLIDAY_REQUEST"])] \
        .groupby("POLICY_ID").size().rename("N_SURRENDER_SIGNAL")
    misselling = inter[inter["CATEGORY"] == "COMPLAINT_MISSELLING"] \
        .groupby("POLICY_ID").size().rename("N_MISSELLING")

    p = policies.set_index("POLICY_ID").join(agg).join(surrender).join(misselling)
    p["AVG_DAYS_LATE"] = p["AVG_DAYS_LATE"].fillna(0.0)
    p["MAX_DAYS_LATE"] = p["MAX_DAYS_LATE"].fillna(0.0)
    p["N_UNPAID"] = p["N_UNPAID"].fillna(0)
    p["N_GRACE"] = p["N_GRACE"].fillna(0)
    p["N_SURRENDER_SIGNAL"] = p["N_SURRENDER_SIGNAL"].fillna(0)
    p["N_MISSELLING"] = p["N_MISSELLING"].fillna(0)

    # Policy-year U-shape: lapse peaks in year 2-3 (after commission clawback window)
    py = p["POLICY_YEAR"].to_numpy()
    year_effect = np.select([py == 1, py == 2, py == 3, py == 4], [0.10, 0.70, 0.55, 0.20], default=-0.25)

    channel_effect = np.select(
        [p["DISTRIBUTION_CHANNEL"] == "TELEMARKETING", p["DISTRIBUTION_CHANNEL"] == "DIGITAL"],
        [0.62, 0.24], default=0.0)

    autodebit = p["PAYMENT_METHOD"].isin(["AUTODEBIT_SAVINGS", "AUTODEBIT_CARD"]).to_numpy()
    method_effect = np.where(autodebit, -0.45, 0.38)

    pti = p["PREMIUM_TO_INCOME_RATIO"].to_numpy()
    afford_effect = 3.1 * np.clip(pti - 0.08, 0, 0.6)

    ul = p["PRODUCT_CODE"].isin(["NLA-UL01", "NLA-UL02"]).to_numpy()

    logit = (
        -4.55
        + 0.030 * p["AVG_DAYS_LATE"].to_numpy()
        + 0.016 * p["MAX_DAYS_LATE"].to_numpy()
        + 0.62 * p["N_UNPAID"].to_numpy()
        + 0.17 * p["N_GRACE"].to_numpy()
        + 0.85 * np.clip(p["N_SURRENDER_SIGNAL"].to_numpy(), 0, 3)
        + 0.40 * np.clip(p["N_MISSELLING"].to_numpy(), 0, 2)
        + year_effect
        + channel_effect
        + method_effect
        + afford_effect
        + 0.22 * ul
        - 0.14 * np.clip(p["RIDER_COUNT"].to_numpy(), 0, 3)
        + rng.normal(0, 0.45, len(p))
    )
    prob = sigmoid(logit)
    label = (rng.random(len(p)) < prob).astype(int)

    p["LAPSED_NEXT_12M"] = label
    p["LAPSE_PROPENSITY_TRUE"] = prob.round(4)  # kept out of the shipped file

    # Policy status as-of: some already lapsed/matured/claimed, rest inforce
    status = np.where(label == 1, "INFORCE", "INFORCE").astype(object)
    already_lapsed = (label == 1) & (rng.random(len(p)) < 0.28)
    status[already_lapsed] = "LAPSED"
    matured = (p["POLICY_YEAR"].to_numpy() > p["POLICY_TERM_YEARS"].to_numpy())
    status[matured] = "MATURED"
    p["POLICY_STATUS"] = status

    lapse_date = []
    for i, s in enumerate(status):
        if s == "LAPSED":
            lapse_date.append((AS_OF - pd.Timedelta(days=int(rng.integers(15, 330)))).date())
        else:
            lapse_date.append(None)
    p["LAPSE_DATE"] = lapse_date

    # OBSERVATION_DATE makes the point-in-time semantics explicit for the Feature Store
    p["OBSERVATION_DATE"] = AS_OF.date()

    out = p.drop(columns=["LAPSE_PROPENSITY_TRUE"]).reset_index()
    return out


# ---------------------------------------------------------------------------
# MAIN
# ---------------------------------------------------------------------------
def main() -> None:
    print("Generating Nusantara Life Assurance synthetic dataset...")

    agents = build_agents()
    print(f"  agents               : {len(agents):>8,}")

    customers = build_customers()
    print(f"  customers            : {len(customers):>8,}")

    policies = build_policies(customers, agents)
    print(f"  policies             : {len(policies):>8,}")

    payments = build_payments(policies)
    print(f"  premium_payments     : {len(payments):>8,}")

    # Payment stress score drives interaction behaviour
    pstress = payments.groupby("POLICY_ID")["DAYS_LATE"].mean()
    pstress = (pstress / 45.0).clip(0, 1)

    interactions = build_interactions(policies, pstress)
    print(f"  customer_interactions: {len(interactions):>8,}")

    claims = build_claims(policies, customers)
    print(f"  claims               : {len(claims):>8,}")

    policies = apply_lapse_label(policies, payments, interactions)

    # Feature columns that the notebook must derive itself are dropped here on purpose,
    # so participants actually do the feature engineering.
    policies = policies.drop(columns=["AVG_DAYS_LATE", "MAX_DAYS_LATE", "N_UNPAID",
                                      "N_GRACE", "N_DUE", "N_SURRENDER_SIGNAL", "N_MISSELLING"])

    col_order = [
        "POLICY_ID", "CUSTOMER_ID", "PRODUCT_CODE", "DISTRIBUTION_CHANNEL", "AGENT_ID",
        "ISSUE_DATE", "POLICY_TERM_YEARS", "SUM_ASSURED", "ANNUAL_PREMIUM", "PAYMENT_MODE",
        "PAYMENT_METHOD", "RIDER_COUNT", "AGE_AT_ISSUE", "PREMIUM_TO_INCOME_RATIO",
        "POLICY_YEAR", "POLICY_STATUS", "LAPSE_DATE", "OBSERVATION_DATE", "LAPSED_NEXT_12M",
    ]
    policies = policies[col_order]

    lapse_rate = policies["LAPSED_NEXT_12M"].mean()
    print(f"\n  lapse rate (label)   : {lapse_rate:.2%}")
    print(f"  claim decisions      : {claims['CLAIM_DECISION'].value_counts().to_dict()}")
    print(f"  median incurred (non-death): "
          f"{claims.loc[claims.CLAIM_TYPE != 'DEATH', 'INCURRED_AMOUNT'].median():,.0f} IDR")

    # Portfolio sanity check that an actuary would run first.
    # Claim ratio compares claims PAID to premium actually COLLECTED over the
    # same multi-year window. Target range for a life portfolio: roughly 40-70%.
    premium_collected = payments["AMOUNT_PAID"].sum()
    claims_paid = claims.loc[claims.CLAIM_DECISION == "APPROVED", "PAID_AMOUNT"].sum()
    claim_ratio = claims_paid / premium_collected * 100
    claim_freq = len(claims) / len(policies) * 100
    print(f"  premium collected    : {premium_collected/1e12:,.2f} T IDR")
    print(f"  claims paid          : {claims_paid/1e12:,.2f} T IDR")
    print(f"  claim ratio          : {claim_ratio:.1f}%   (target 40-70%)")
    print(f"  claim frequency      : {claim_freq:.1f} claims per 100 policies")
    if not 30 <= claim_ratio <= 80:
        print("  WARNING: claim ratio outside plausible range - retune build_claims()")

    writes = [
        ("customers.parquet", customers),
        ("policies.parquet", policies),
        ("premium_payments.parquet", payments),
        ("claims.parquet", claims),
        ("customer_interactions.parquet", interactions),
        ("agents.parquet", agents),
    ]
    print()
    for fname, df in writes:
        path = os.path.join(OUT_DIR, fname)
        df.to_parquet(path, index=False, compression="snappy")
        print(f"  wrote {fname:<32} {len(df):>8,} rows  {os.path.getsize(path)/1e6:>6.2f} MB")

    csv_path = os.path.join(OUT_DIR, "products.csv")
    PRODUCTS.to_csv(csv_path, index=False)
    print(f"  wrote {'products.csv':<32} {len(PRODUCTS):>8,} rows  {os.path.getsize(csv_path)/1e6:>6.2f} MB")

    total = sum(os.path.getsize(os.path.join(OUT_DIR, f)) for f in os.listdir(OUT_DIR))
    print(f"\n  total data/ size     : {total/1e6:.2f} MB")


if __name__ == "__main__":
    main()
