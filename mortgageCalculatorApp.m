function mortgageCalculatorApp
%MORTGAGECALCULATORAPP Explore a fixed-rate mortgage in CZK.
%   Run mortgageCalculatorApp to open the calculator with a fictional loan.

    navy = '#163453';
    blue = [32 89 165] / 255;
    teal = [8 127 118] / 255;
    muted = '#50667C';
    background = '#EFF3F7';
    fig = uifigure('Name', 'Mortgage Calculator', 'Visible', 'off', ...
        'Position', [100 100 1160 640], 'AutoResizeChildren', 'off');
    if isprop(fig, 'Theme')
        theme(fig, 'light');
    end
    movegui(fig, 'center');
    layout = uigridlayout(fig, [3 2], 'ColumnWidth', {266, '1x'}, ...
        'RowHeight', {70, 88, '1x'}, 'Padding', [18 16 18 16], ...
        'RowSpacing', 14, 'ColumnSpacing', 16, 'Scrollable', 'on', ...
        'BackgroundColor', background);
    header = uigridlayout(layout, [2 1], 'BackgroundColor', navy, ...
        'Padding', [18 10 18 10], 'RowHeight', {28, 20}, 'RowSpacing', 2);
    header.Layout.Column = [1 2];
    uilabel(header, 'Text', 'Mortgage Calculator', 'FontSize', 23, ...
        'FontWeight', 'bold', 'FontColor', 'white');
    uilabel(header, 'Text', 'Fixed annual rate with monthly payments in CZK', ...
        'FontSize', 14, 'FontColor', '#D6E6F5');

    inputs = uigridlayout(layout, [11 1], 'BackgroundColor', 'white', ...
        'Padding', [18 18 18 18], 'RowSpacing', 10, ...
        'RowHeight', {32, 20, 36, 20, 36, 20, 36, 10, 40, 36, '1x'});
    inputs.Layout.Row = [2 3];
    inputs.Layout.Column = 1;
    uilabel(inputs, 'Text', 'Loan parameters', 'FontWeight', 'bold', ...
        'FontSize', 18, 'FontColor', navy);
    labels = {'Loan amount (CZK)', 'Nominal annual rate (%)', 'Term (years)'};
    defaults = {'3500000', '4.5', '25'};
    fields = gobjects(1, 3);
    for k = 1:3
        uilabel(inputs, 'Text', labels{k}, 'FontColor', muted, 'FontSize', 14);
        fields(k) = uieditfield(inputs, 'text', 'Value', defaults{k}, ...
            'FontSize', 16, 'FontColor', navy, 'BackgroundColor', 'white', ...
            'ValueChangingFcn', @invalidate, 'ValueChangedFcn', @invalidate);
    end
    calculate = uibutton(inputs, 'Text', 'Calculate', 'BackgroundColor', blue, ...
        'FontColor', 'white', 'FontSize', 15, 'FontWeight', 'bold', ...
        'ButtonPushedFcn', @refreshResults);
    calculate.Layout.Row = 9;
    uibutton(inputs, 'Text', 'Reset example', 'BackgroundColor', background, ...
        'FontColor', navy, 'FontSize', 14, 'ButtonPushedFcn', @reset);
    message = uilabel(inputs, 'WordWrap', 'on', 'Text', '', ...
        'VerticalAlignment', 'top', 'FontSize', 13, 'FontColor', muted);

    summary = uigridlayout(layout, [1 4], 'Padding', [0 0 0 0], ...
        'ColumnWidth', {'2x', '2x', '2x', '1x'}, 'BackgroundColor', background);
    summary.Layout.Row = 2;
    summary.Layout.Column = 2;
    titles = {'Monthly payment (CZK)', 'Total repayment (CZK)', ...
        'Total interest (CZK)', 'Payments'};
    values = gobjects(1, 4);
    for k = 1:4
        card = uigridlayout(summary, [2 1], 'BackgroundColor', 'white', ...
            'Padding', [12 10 10 10], 'RowSpacing', 2, 'RowHeight', {24, '1x'});
        uilabel(card, 'Text', titles{k}, 'FontSize', 13, 'FontColor', muted);
        values(k) = uilabel(card, 'Text', '', 'FontSize', 21, ...
            'FontWeight', 'bold', 'FontColor', navy);
    end
    values(1).FontColor = teal;

    tabs = uitabgroup(layout);
    overview = uitab(tabs, 'Title', 'Repayment charts');
    charts = uigridlayout(overview, [1 2], 'BackgroundColor', 'white', ...
        'Padding', [12 16 12 16], 'ColumnSpacing', 16);
    balanceAxes = uiaxes(charts);
    splitAxes = uiaxes(charts);
    details = uitab(tabs, 'Title', 'Monthly schedule');
    sheet = uigridlayout(details, [2 2], 'RowHeight', {32, '1x'}, ...
        'ColumnWidth', {'1x', 126}, 'BackgroundColor', 'white');
    uilabel(sheet, 'Text', 'Amounts in CZK, rounded for display', ...
        'FontColor', muted, 'FontSize', 13);
    exportButton = uibutton(sheet, 'Text', 'Export CSV', 'FontColor', navy, ...
        'BackgroundColor', background, 'ButtonPushedFcn', @exportSchedule);
    payments = uitable(sheet, 'RowName', {}, 'ColumnName', ...
        {'Month', 'Opening balance', 'Payment', 'Interest', 'Principal', 'Closing balance'}, ...
        'ColumnWidth', {64, '7x', '5x', '5x', '5x', '7x'}, 'FontSize', 13);
    payments.Layout.Column = [1 2];
    addStyle(payments, uistyle('HorizontalAlignment', 'right'));

    schedule = table();
    fig.SizeChangedFcn = @resize;
    refreshResults();
    fig.Visible = 'on';

    function resize(~, ~)
        % Keep the controls usable with scrollbars in very small windows.
        layout.ColumnWidth = {266, max(730, fig.Position(3) - 318)};
        layout.RowHeight = {70, 88, max(392, fig.Position(4) - 218)};
    end

    function invalidate(~, ~)
        if isempty(schedule)
            return
        end
        schedule = table();
        exportButton.Enable = 'off';
        payments.Data = {};
        for index = 1:4
            values(index).Text = '-';
        end
        legend(splitAxes, 'off');
        cla(balanceAxes, 'reset');
        cla(splitAxes, 'reset');
        message.FontColor = muted;
        message.Text = 'Select Calculate to update the results.';
    end

    function refreshResults(~, ~)
        invalidate();
        try
            numbers = cell(1, 3);
            for index = 1:3
                text = strtrim(fields(index).Value);
                if contains(text, ',')
                    error('Mortgage:InvalidNumber', ...
                        'Use a decimal point and omit thousands separators.');
                end
                numbers{index} = str2double(text);
            end
            [result, rows] = calculateMortgage(numbers{:});
        catch err
            if ~startsWith(err.identifier, 'Mortgage:')
                rethrow(err);
            end
            message.FontColor = '#A12829';
            message.Text = err.message;
            return
        end

        values(1).Text = money(result.MonthlyPayment);
        values(2).Text = money(result.TotalRepayment);
        values(3).Text = money(result.TotalInterest);
        values(4).Text = string(result.PaymentCount);
        % Leave room for large values at the minimum card width.
        for index = 1:3
            values(index).FontSize = min(21, floor(300 / strlength(values(index).Text)));
        end
        payments.Data = [string(rows.Month), money(rows{:, 2:end})];
        drawCharts(balanceAxes, splitAxes, rows, blue, teal, navy);
        schedule = rows;
        exportButton.Enable = 'on';
        message.FontColor = muted;
        message.Text = 'Payments are due at the end of each month.';
    end

    function reset(~, ~)
        for index = 1:3
            fields(index).Value = defaults{index};
        end
        tabs.SelectedTab = overview;
        refreshResults();
    end

    function exportSchedule(~, ~)
        [file, folder] = uiputfile('*.csv', 'Export monthly schedule', 'mortgage.csv');
        if isequal(file, 0)
            return
        end
        try
            writetable(schedule, fullfile(folder, file), 'FileType', 'text', 'Delimiter', ',');
        catch err
            uialert(fig, err.message, 'Could not save schedule');
        end
    end
end

function formatted = money(amounts)
    formatted = reshape(compose("%.2f", amounts(:)), size(amounts));
    formatted = regexprep(formatted, '(\d)(?=(\d{3})+\.)', '$1,');
end

function drawCharts(balance, split, rows, blue, teal, navy)
    months = height(rows);
    time = (0:months)';
    unit = 'Month';
    if months >= 36
        time = time / 12;
        unit = 'Year';
    end
    plot(balance, time, [rows.OpeningBalance(1); rows.ClosingBalance], ...
        'Color', blue, 'LineWidth', 2.5);
    title(balance, 'Remaining balance');
    if months == 1
        parts = bar(split, 1, [rows.Principal, rows.Interest], 'stacked');
        parts(1).FaceColor = teal;
        parts(2).FaceColor = blue;
        xlim(split, [0.5 1.5]);
        xticks(split, 1);
    else
        % Two filled bands share the principal curve. Using fill avoids
        % an area legend rendering warning in MATLAB R2025b.
        x = [time(2:end); flipud(time(2:end))];
        lower = [rows.Principal; zeros(months, 1)];
        upper = [rows.Payment; flipud(rows.Principal)];
        parts = fill(split, x, lower, teal, x, upper, blue);
        xlim(split, [time(2) time(end)]);
    end
    set(parts, 'EdgeColor', 'none');
    title(split, 'Payment breakdown');
    ylim(split, [0 rows.Payment(1) * 1.2]);
    legend(split, parts, {'Principal', 'Interest'}, 'Location', 'north', ...
        'Orientation', 'horizontal', 'Box', 'off', 'FontSize', 11);
    xlim(balance, [0 time(end)]);
    for ax = [balance, split]
        ax.FontSize = 12;
        ax.Title.FontSize = 16;
        ax.Title.Color = navy;
        ax.XColor = navy;
        ax.YColor = navy;
        ax.Box = 'off';
        ax.YGrid = 'on';
        ax.GridAlpha = 0.12;
        if ax.YLim(2) >= 100
            ax.YAxis.Exponent = 0;
            ytickformat(ax, '%,.0f');
        end
        xlabel(ax, unit);
        ylabel(ax, 'CZK');
        if months <= 12 && (ax == balance || months > 1)
            xticks(ax, ceil(ax.XLim(1)):months);
        end
    end
end
