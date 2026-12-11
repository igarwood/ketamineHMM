function p = beta_compare_cdf0_optimized(beta_a1,beta_b1,beta_a2,beta_b2)
% Pr(Delta <= 0) for Delta = X1 - X2, X1~Beta(a1,b1), X2~Beta(a2,b2), i.e.
% Pr(X1 <= X2) = int_0^1 F1(x) f2(x) dx, computed directly (no Delta grid).
% Uses the logistic change of variables x = 1/(1+exp(-y)) with a log-space
% density so Beta parameters < 1 (endpoint singularities) cause no warnings.

params = [beta_a1 beta_b1 beta_a2 beta_b2];
bad = ~isfinite(params) | params <= 0;
if any(bad)
    error('beta_compare_cdf0_optimized:invalidParams', ...
        ['Beta parameters must be finite and > 0; got a1=%g b1=%g a2=%g b2=%g ' ...
         '(%d invalid).'], params(1), params(2), params(3), params(4), nnz(bad));
end

logB2 = betaln(beta_a2,beta_b2);

    function g = integrand(y)
        logt = -(max(-y,0) + log1p(exp(-abs(y))));   % log x
        logs = -(max( y,0) + log1p(exp(-abs(y))));   % log(1-x)
        x = min(max(exp(logt),0),1);
        % f2(x) * dx/dy = x^a2 (1-x)^b2 / B(a2,b2)
        g = betainc(x,beta_a1,beta_b1) .* exp(beta_a2.*logt + beta_b2.*logs - logB2);
    end

% Integrand decays like exp(-min(a2,b2+..)*|y|); beyond |y|=800 x underflows
% to 0/1 in double precision, so integrate the finite range in pieces
% (more robust than (-Inf,Inf) when parameters are very small).
edges = [-800 -200 -50 -10 0 10 50 200 800];
p = 0;
for e = 1:numel(edges)-1
    p = p + integral(@integrand,edges(e),edges(e+1),'AbsTol',1e-12,'RelTol',1e-9);
end
if ~isfinite(p)
    error('beta_compare_cdf0_optimized:nonfinite', ...
        'Non-finite result for a1=%g b1=%g a2=%g b2=%g.', ...
        beta_a1,beta_b1,beta_a2,beta_b2);
end
end
