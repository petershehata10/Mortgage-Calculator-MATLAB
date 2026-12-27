function tests = testCalculateMortgage
%TESTCALCULATEMORTGAGE Regression examples and accounting identities.
    tests = functiontests(localfunctions);
end

function setupOnce(testCase)
    root = fileparts(fileparts(mfilename('fullpath')));
    testCase.applyFixture(matlab.unittest.fixtures.PathFixture(root));
end

function testReferenceLoan(testCase)
    % References computed independently by discounting each unit payment
    % using decimal arithmetic and dividing the loan by their sum.
    [result, rows] = calculateMortgage(1200, 12, 1);
    verifyEqual(testCase, result.MonthlyPayment, 106.618546414010, 'AbsTol', 1e-10);
    verifyEqual(testCase, result.TotalRepayment, 1279.422556968121, 'AbsTol', 1e-10);
    verifyEqual(testCase, result.TotalInterest, 79.422556968121, 'AbsTol', 1e-10);
    verifyEqual(testCase, rows.Interest(1), 12, 'AbsTol', 1e-12);
    verifyEqual(testCase, rows.ClosingBalance(1), 1105.38145358599, 'AbsTol', 1e-10);
end

function testZeroInterest(testCase)
    [result, rows] = calculateMortgage(120000, 0, 10);
    verifyEqual(testCase, result.MonthlyPayment, 1000);
    verifyEqual(testCase, result.TotalRepayment, 120000);
    verifyEqual(testCase, result.TotalInterest, 0);
    verifyEqual(testCase, rows.Interest, zeros(120, 1));
    verifyEqual(testCase, rows.ClosingBalance, (119000:-1000:0)', 'AbsTol', 1e-10);
end

function testSinglePayment(testCase)
    [result, rows] = calculateMortgage(50000, 6, 1/12);
    verifyEqual(testCase, result.PaymentCount, 1);
    verifyEqual(testCase, rows{1, :}, [1 50000 50250 250 50000 0], 'AbsTol', 1e-9);
end

function testShortAndFractionalTerms(testCase)
    [result, rows] = calculateMortgage(12000, 6, 0.25);
    verifySize(testCase, rows, [3 6]);
    verifyEqual(testCase, result.MonthlyPayment, 4040.066500277775, 'AbsTol', 1e-10);
    verifyEqual(testCase, result.TotalInterest, 120.199500833326, 'AbsTol', 1e-10);
    result = calculateMortgage(10000, 4, 2.5);
    verifyEqual(testCase, result.PaymentCount, 30);
    result = calculateMortgage(10000, 4, 97/12);
    verifyEqual(testCase, result.PaymentCount, 97);
end

function testSmallPositiveRate(testCase)
    result = calculateMortgage(100000, 1e-12, 30);
    verifyEqual(testCase, result.MonthlyPayment, 277.77777777781956, 'AbsTol', 1e-12);
    verifyEqual(testCase, result.TotalInterest, 1.504166666666688e-8, 'RelTol', 1e-12);
end

function testNumericInputTypes(testCase)
    [result, rows] = calculateMortgage(uint32(1200), single(12), single(7/12));
    verifyEqual(testCase, result.PaymentCount, 7);
    verifyClass(testCase, rows.OpeningBalance, 'double');
    verifyEqual(testCase, rows.Interest(1), 12, 'AbsTol', 1e-12);
    verifyError(testCase, @() calculateMortgage(1200, 12, single(0.58)), ...
        'Mortgage:InvalidTerm');
end

function testExampleLoan(testCase)
    result = calculateMortgage(3500000, 4.5, 25);
    verifyEqual(testCase, result.MonthlyPayment, 19454.136728669616, 'AbsTol', 1e-9);
    verifyEqual(testCase, result.TotalRepayment, 5836241.018600885, 'AbsTol', 1e-7);
    verifyEqual(testCase, result.TotalInterest, 2336241.018600885, 'AbsTol', 1e-7);
end

function testScheduleAccounting(testCase)
    loans = [1200 12 1; 0.01 0 1/12; 100000 0 13; 200000 5.25 30; ...
        50000 1e-14 40; 3500000 4.5 25; 1e9 100 100];
    for loan = loans'
        amount = loan(1);
        [result, rows] = calculateMortgage(amount, loan(2), loan(3));
        count = loan(3) * 12;
        balanceTol = 32 * eps(amount);
        totalTol = 128 * eps(result.TotalRepayment);
        verifySize(testCase, rows, [count 6]);
        verifyEqual(testCase, rows.Month, (1:count)');
        verifyEqual(testCase, rows.OpeningBalance, [amount; rows.ClosingBalance(1:end-1)]);
        verifyEqual(testCase, rows.ClosingBalance(end), 0, 'AbsTol', balanceTol);
        verifyTrue(testCase, all(rows.ClosingBalance <= rows.OpeningBalance));
        verifyTrue(testCase, all(rows.Principal > 0 & rows.Interest >= 0));
        verifyEqual(testCase, rows.Payment, repmat(result.MonthlyPayment, count, 1));
        verifyEqual(testCase, rows.Principal + rows.Interest, rows.Payment, ...
            'RelTol', 1e-13);
        verifyEqual(testCase, rows.Interest, rows.OpeningBalance * loan(2) / 1200, ...
            'AbsTol', balanceTol);
        verifyEqual(testCase, rows.OpeningBalance - rows.Principal, ...
            rows.ClosingBalance, 'AbsTol', balanceTol);
        verifyEqual(testCase, sum(rows.Principal), amount, 'RelTol', 1e-13);
        verifyEqual(testCase, sum(rows.Payment), result.TotalRepayment, 'AbsTol', totalTol);
        verifyEqual(testCase, amount + result.TotalInterest, result.TotalRepayment, ...
            'AbsTol', totalTol);
    end
end

function testInvalidNumbers(testCase)
    for invalid = {[], '', '500', "10", NaN, Inf, -Inf, 1+2i, [1 2], true, {}}
        for index = 1:3
            values = {1000, 5, 3};
            values{index} = invalid{1};
            verifyError(testCase, @() calculateMortgage(values{:}), 'Mortgage:InvalidNumber');
        end
    end
end

function testOutOfRange(testCase)
    loans = [-1 5 1; 0 5 1; 0.001 5 1; 1e9+1 5 1; 1 -1 1; 1 101 1; ...
        1 5 -1; 1 5 101; realmax 5 1; 1 realmax 1; 1 5 realmax];
    for loan = loans'
        verifyError(testCase, @() calculateMortgage(loan(1), loan(2), loan(3)), ...
            'Mortgage:OutOfRange');
    end
    for term = [0 0.01 1.1 2.500001]
        verifyError(testCase, @() calculateMortgage(1000, 5, term), 'Mortgage:InvalidTerm');
    end
end
