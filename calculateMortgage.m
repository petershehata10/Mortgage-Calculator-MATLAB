function [summary, schedule] = calculateMortgage(principal, annualRate, years)
%CALCULATEMORTGAGE Fixed-rate loan with payments at the end of each month.
%   [SUMMARY, SCHEDULE] = calculateMortgage(PRINCIPAL, ANNUALRATE, YEARS)
%   accepts a principal in CZK, a nominal annual rate in percent and a
%   term in years corresponding to a whole number of months.
%   SUMMARY contains MonthlyPayment, TotalRepayment, TotalInterest and
%   PaymentCount. SCHEDULE is a table with one row per payment. Monetary
%   values are in CZK and are not rounded to cents.

    principal = checkedScalar(principal, 'Loan amount', 0.01, 1e9);
    annualRate = checkedScalar(annualRate, 'Annual interest rate', 0, 100);
    months = paymentCount(years);
    rate = annualRate / 1200;

    if rate == 0
        payment = principal / months;
    else
        % Avoid cancellation in 1 - (1 + rate)^(-months) near zero.
        payment = principal * (rate / -expm1(-months * log1p(rate)));
    end

    schedule = amortizationSchedule(principal, rate, months, payment);
    summary.MonthlyPayment = payment;
    summary.TotalRepayment = months * payment;
    % Summing interest preserves tiny amounts lost in repayment - principal.
    summary.TotalInterest = sum(schedule.Interest);
    summary.PaymentCount = months;
end

function value = checkedScalar(value, label, lower, upper)
    if ~isnumeric(value) || ~isscalar(value) || ~isreal(value) || ~isfinite(value)
        error('Mortgage:InvalidNumber', '%s must be a finite real number.', label);
    end
    value = full(double(value));
    if value < lower || value > upper
        error('Mortgage:OutOfRange', '%s must be between %.12g and %.12g.', ...
            label, lower, upper);
    end
end

function months = paymentCount(years)
    rawMonths = 12 * checkedScalar(years, 'Loan term in years', 0, 100);
    months = round(rawMonths);
    % Allow only representation error in a term such as 7/12 years.
    tolerance = 4 * eps(rawMonths);
    if isa(years, 'single')
        tolerance = double(eps(single(rawMonths)));
    end
    if months < 1 || abs(rawMonths - months) > tolerance
        error('Mortgage:InvalidTerm', ...
            'Enter a term of 1 to 1200 whole months in years (e.g. 2.5).');
    end
end

function schedule = amortizationSchedule(principal, rate, months, payment)
    month = (1:months)';
    remaining = months - month;
    if rate == 0
        closing = principal * (remaining / months);
        principalPaid = repmat(payment, months, 1);
    else
        % Value the remaining payments directly. Forward subtraction would
        % amplify early roundoff by (1 + rate) each month. At maturity the
        % numerator is exactly zero because no payments remain.
        growth = log1p(rate);
        closing = principal * (expm1(-remaining * growth) / expm1(-months * growth));
        % The principal portion grows by (1 + rate) per month. Discount
        % from the last payment to avoid subtracting nearly equal amounts.
        principalPaid = payment * exp(-(remaining + 1) * growth);
    end
    opening = [principal; closing(1:end-1)];
    interest = opening * rate;
    schedule = table(month, opening, repmat(payment, months, 1), interest, ...
        principalPaid, closing, 'VariableNames', {'Month', 'OpeningBalance', ...
        'Payment', 'Interest', 'Principal', 'ClosingBalance'});
end
