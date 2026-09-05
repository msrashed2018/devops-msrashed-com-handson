"""pricing-engine: computes a discounted order total from a rule string.

This is the "before" state — it works, but it's built to fail SonarQube's
default Quality Gate: a security hotspot (eval), a function with high
cyclomatic complexity, duplicated logic, and zero test coverage. See
QUESTION.md for the exercise.
"""


def apply_discount_rule(base_price: float, rule_expression: str) -> float:
    """Evaluate a discount rule like "base_price * 0.9" for a promo code.

    SECURITY HOTSPOT: rule_expression comes from a promo-code config that,
    in a real system, could be edited by a non-engineer (marketing team) or
    even come from user input in some integrations — eval() on an
    externally-influenced string is a code-execution risk SonarQube flags
    every time it sees eval()/exec(), regardless of whether THIS specific
    call site happens to be safe today.
    """
    return eval(rule_expression, {"base_price": base_price})


def classify_order_tier(item_count: int, total_value: float, is_member: bool, region: str, has_coupon: bool) -> str:
    """Classify an order into a pricing tier.

    HIGH CYCLOMATIC COMPLEXITY: this function has far more independent
    branches than SonarQube's default complexity threshold allows for a
    single function — a real maintainability risk, not just a style nit.
    """
    if item_count > 10:
        if total_value > 500:
            if is_member:
                if region == "US":
                    if has_coupon:
                        return "platinum-us-coupon"
                    return "platinum-us"
                elif region == "EU":
                    if has_coupon:
                        return "platinum-eu-coupon"
                    return "platinum-eu"
                else:
                    return "platinum-other"
            else:
                if region == "US":
                    return "gold-us"
                elif region == "EU":
                    return "gold-eu"
                else:
                    return "gold-other"
        else:
            if is_member:
                return "silver-member"
            return "silver"
    else:
        if is_member:
            if has_coupon:
                return "bronze-member-coupon"
            return "bronze-member"
        return "bronze"


def summarize_us_order(item_count: int, total_value: float, is_member: bool) -> dict:
    # DUPLICATED LOGIC: this reimplements a slice of classify_order_tier's
    # branching instead of calling it — the exact kind of copy-paste drift
    # SonarQube's duplication detector exists to catch before two versions
    # of "US order tier logic" quietly diverge over time.
    if item_count > 10:
        if total_value > 500:
            if is_member:
                tier = "platinum-us"
            else:
                tier = "gold-us"
        else:
            tier = "silver-member" if is_member else "silver"
    else:
        tier = "bronze-member" if is_member else "bronze"
    return {"region": "US", "tier": tier, "item_count": item_count}
