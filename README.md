# Mortgage Calculator for MATLAB

Explore how a fixed-rate mortgage is repaid, month by month. The app shows the monthly payment, total repayment, total interest and payment count. The charts track the outstanding balance and how each payment shifts from interest to principal.

![MATLAB app showing the example loan and repayment charts](docs/mortgage-calculator.png)

## Run the app

Tested with **MATLAB R2025b on Windows**. The app uses base MATLAB, including `uifigure`, `uigridlayout`, `uiaxes`, `uitable` and `writetable`. No add-on toolboxes or external services are required.

Download or clone this repository, open its root folder in MATLAB and run the following command.

```matlab
mortgageCalculatorApp
```

The app opens with a fictional loan of 3,500,000 CZK at 4.5% for 25 years. Edit the inputs and select **Calculate**. Editing clears the previous results and disables export. **Reset example** restores the starting loan, charts and schedule.

Use a decimal point and omit thousands separators in the input fields.

| Input | Accepted values |
| --- | --- |
| Loan amount | 0.01 to 1,000,000,000 CZK |
| Nominal annual rate | 0 to 100% |
| Term in years | 1 to 1,200 whole months, expressed in years. For example, 2.5 years gives 30 payments. |

These application limits bound the size of the schedule and the range of calculations. The model accepts finite real scalars and allows only floating-point roundoff when checking for whole months.

## Example and schedule

The calculation also runs independently of the interface. For a loan of 1,200 CZK at 12% over one year, run the following in MATLAB.

```matlab
[summary, schedule] = calculateMortgage(1200, 12, 1)
```

| Result | Value |
| --- | ---: |
| Monthly payment | 106.62 CZK |
| Total repayment | 1,279.42 CZK |
| Total interest | 79.42 CZK |
| Payments | 12 |

The first payment covers 12.00 CZK of interest and 94.62 CZK of principal, leaving 1,105.38 CZK. Each row gives the month, opening balance, payment, interest, principal repaid and closing balance. The next month opens at the previous closing balance.

The **Monthly schedule** tab shows the same six columns. **Export CSV** writes the numeric schedule with column headers, before display rounding.

![Monthly schedule for the default 25-year loan in MATLAB](docs/monthly-schedule.png)

## Mathematical model

Let $P$ be the original principal, $r$ the nominal annual rate in percent and $y$ the term in years. The monthly rate is $i=r/1200$ and the payment count is $N=12y$. Each payment $M$ is due at the end of the month.

$$
M =
\begin{cases}
\dfrac{P i}{1-(1+i)^{-N}} & i>0 \\
\dfrac{P}{N} & i=0
\end{cases}
$$

For positive rates the denominator is evaluated as `-expm1(-N * log1p(i))` to preserve precision close to zero. After payment $k$, the balance is the present value of the remaining payments.

$$
B_k =
\begin{cases}
P\dfrac{1-(1+i)^{-(N-k)}}{1-(1+i)^{-N}} & i>0 \\
P\dfrac{N-k}{N} & i=0
\end{cases}
$$

This gives $B_0=P$ and $B_N=0$ directly and avoids accumulating rounding errors across months. Interest in month $k$ is $iB_{k-1}$. The principal component is $M-iB_{k-1}$, evaluated as $M(1+i)^{-(N-k+1)}$ to preserve small principal payments. Total repayment is $NM$. Total interest is the sum of the monthly interest amounts.

Calculations use double precision. The interface rounds monetary amounts to two decimal places only for display. The displayed monthly payments may therefore sum to a different amount than the displayed total. Actual lender schedules may apply monthly rounding. The model excludes fees, taxes, insurance, extra payments and rate changes.

## Tests

Run the tests from the repository root in MATLAB.

```matlab
results = runtests('tests');
assertSuccess(results)
```

The tests use `matlab.unittest` and independent reference payments calculated by discounting each monthly cash flow using decimal arithmetic. They cover invalid inputs, zero and very small rates, single payments, fractional years, long terms, balance continuity and repayment totals.

## Project files

| Path | Purpose |
| --- | --- |
| `mortgageCalculatorApp.m` | Native interface, input handling, charts, schedule and CSV export |
| `calculateMortgage.m` | Validation, loan summary and amortization table |
| `tests/testCalculateMortgage.m` | Automated numerical and validation tests |
| `docs/` | Screenshots captured with MATLAB `exportapp` |

## Academic background

The original university project received **34/34 (A)**. The separate numerical model, corrected repayment timeline, redesigned interface, detailed schedule, CSV export and automated tests are subsequent portfolio improvements.

**Peter Shehata**<br>
Electrical Engineering Student<br>
Brno University of Technology
