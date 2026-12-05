function T = conventional_hil_results_table(testResults)
%CONVENTIONAL_HIL_RESULTS_TABLE Serialize one test result per CSV row.
% Text and variable-size values are reduced to scalar text. Numeric metrics
% remain numeric when every test supplies a real scalar (or an empty value).

if ~isstruct(testResults)
    error('conventional_hil_results_table:InputType', ...
        'Test results must be a struct array.');
end

n = numel(testResults);
fixedNames = {'TestId','Category','Seed','Status','InputJSON', ...
    'ExpectedJSON','ActualJSON','MaxAbsError','ExecutionSeconds', ...
    'UARTRoundTripSeconds','FPGAComputeSeconds','ErrorDetails','ExecutionMode'};
numericNames = {'Seed','MaxAbsError','ExecutionSeconds', ...
    'UARTRoundTripSeconds','FPGAComputeSeconds'};
columns = cell(1,numel(fixedNames)+1);

for k = 1:numel(fixedNames)
    name = fixedNames{k};
    if ismember(name,numericNames) && hasScalarNumericColumn(testResults,name)
        columns{k} = numericColumn(testResults,name,n);
    else
        columns{k} = textColumn(testResults,name,n);
    end
end

knownNames = intersect(fixedNames,fieldnames(testResults),'stable');
extraNames = setdiff(fieldnames(testResults),knownNames,'stable');
extraColumn = strings(n,1);
for row = 1:n
    extra = struct();
    for k = 1:numel(extraNames)
        extra.(extraNames{k}) = testResults(row).(extraNames{k});
    end
    extraColumn(row) = string(encodeJSON(extra));
end
columns{end} = extraColumn;
names = [fixedNames,{'AdditionalFieldsJSON'}];
T = table(columns{:},'VariableNames',names);
end

function tf = hasScalarNumericColumn(rows,name)
tf = true;
for k = 1:numel(rows)
    if ~isfield(rows,name), continue; end
    value = rows(k).(name);
    if isempty(value) && isnumeric(value), continue; end
    if ~(isnumeric(value)||islogical(value)) || ~isscalar(value) || ~isreal(value)
        tf = false;
        return;
    end
end
end

function values = numericColumn(rows,name,n)
values = NaN(n,1);
for k = 1:n
    if isfield(rows,name) && ~isempty(rows(k).(name))
        values(k) = double(rows(k).(name));
    end
end
end

function values = textColumn(rows,name,n)
values = strings(n,1);
for k = 1:n
    if isfield(rows,name)
        values(k) = scalarText(rows(k).(name));
    end
end
end

function value = scalarText(input)
if ischar(input) && (isrow(input)||isempty(input))
    value = string(input);
elseif isstring(input) && isscalar(input) && ~ismissing(input)
    value = input;
elseif isempty(input)
    value = "";
else
    value = string(encodeJSON(input));
end
end

function text = encodeJSON(value)
try
    text = jsonencode(jsonCompatible(value));
catch
    try
        displayText = strtrim(evalc('disp(value)'));
    catch
        displayText = class(value);
    end
    text = jsonencode(displayText);
end
end

function output = jsonCompatible(input)
if isnumeric(input) && ~isreal(input)
    output = struct('real',jsonCompatible(real(input)), ...
        'imag',jsonCompatible(imag(input)));
elseif isstruct(input)
    output = input;
    names = fieldnames(input);
    for row = 1:numel(input)
        for k = 1:numel(names)
            output(row).(names{k}) = jsonCompatible(input(row).(names{k}));
        end
    end
elseif iscell(input)
    output = cell(size(input));
    for k = 1:numel(input)
        output{k} = jsonCompatible(input{k});
    end
elseif iscategorical(input)
    output = cellstr(input);
elseif isdatetime(input) || isduration(input)
    output = cellstr(string(input));
else
    output = input;
end
end
