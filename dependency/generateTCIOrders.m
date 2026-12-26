function orders = generateTCIOrders(nSegment, nOrder, options)
%GENERATETCIORDERS Generate pseudorandom orders with different predecessors.
arguments
    nSegment (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(nSegment,3)}
    nOrder (1,1) double {mustBeInteger} = 2
    options.maxAttempts (1,1) double {mustBeInteger, mustBePositive} = 10000
end
if nOrder ~= 2
    error('generateTCIOrders:TwoOrdersRequired', ...
        'This implementation currently generates exactly two orders.');
end
for attempt = 1:options.maxAttempts
    candidate = [randperm(nSegment).',randperm(nSegment).'];
    predecessor = zeros(nSegment,2);
    for iOrder = 1:2
        thisOrder = candidate(:,iOrder);
        predecessor(thisOrder(2:end),iOrder) = thisOrder(1:end-1);
    end
    if all(predecessor(:,1) ~= predecessor(:,2))
        orders = candidate;
        return;
    end
end
error('generateTCIOrders:CouldNotFindOrders', ...
    'Could not find two orders with different predecessor contexts.');
end
