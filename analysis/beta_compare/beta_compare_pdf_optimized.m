function [fDelta,Delta] = beta_compare_pdf_optimized(beta_a1,beta_b1,beta_a2,beta_b2,Delta)
% PDF of Delta = X1 - X2 style difference of two Beta variables, evaluated
% by numerical integration of the product of the two Beta densities.
%
% Safeguards against warnings:
%  - Beta parameters < 1 give integrable singularities at the integration
%    endpoints. The integral is therefore done after a logistic change of
%    variables (w = lo + L*t, t = 1/(1+exp(-x)), x in (-Inf,Inf)), which
%    pushes the endpoints to infinity where the integrand decays smoothly,
%    and the integrand is evaluated in log-space (no 0*Inf, no NaN).
%  - Invalid parameters (NaN, Inf, <= 0) raise an error instead of being
%    silently replaced.

params = [beta_a1 beta_b1 beta_a2 beta_b2];
bad = ~isfinite(params) | params <= 0;
if any(bad)
    error('beta_compare_pdf_optimized:invalidParams', ...
        ['Beta parameters must be finite and > 0; got a1=%g b1=%g a2=%g b2=%g ' ...
         '(%d invalid).'], params(1), params(2), params(3), params(4), nnz(bad));
end

tiny = 1e-3;
if isempty(Delta)
    Delta = linspace(-1+tiny,1-tiny,10000);
end

fDelta = zeros(size(Delta));
logNorm = betaln(beta_a1,beta_b1) + betaln(beta_a2,beta_b2);

for i = 1:length(Delta)
    delta = Delta(i);
    d = abs(delta);
    if d >= 1
        error('beta_compare_pdf_optimized:invalidDelta', '|Delta| must be < 1, got %g.', delta);
    end
    L = 1 - d;
    logL = log(L);

    % integrand in x; includes Jacobian dw = L*t*(1-t) dx
    fun = @(x) exp(logIntegrand(x));
    fDelta(i) = integral(fun,-Inf,Inf,'AbsTol',1e-12,'RelTol',1e-8);
end

    function lf = logIntegrand(x)
        % numerically stable log(t) and log(1-t) for t = logistic(x)
        logt = -(max(-x,0) + log1p(exp(-abs(x))));
        logs = -(max( x,0) + log1p(exp(-abs(x))));   % log(1-t)
        t = exp(logt);
        s = exp(logs);
        if delta <= 0
            lw  = logL + logt;          % log w
            l1w = log(s + d.*t);        % log(1-w)
            lv  = log(L.*t + d);        % log(w-delta)
            l1v = logL + logs;          % log(1-(w-delta))
        else
            lw  = log(d + L.*t);
            l1w = logL + logs;
            lv  = logL + logt;
            l1v = log(s + d.*t);
        end
        lf = (beta_a1-1).*lw + (beta_b1-1).*l1w ...
           + (beta_a2-1).*lv + (beta_b2-1).*l1v ...
           - logNorm + logL + logt + logs;
    end
end
