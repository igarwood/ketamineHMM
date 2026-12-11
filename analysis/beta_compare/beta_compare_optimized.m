function [prob_diff, ks_dist, Z, FZ] = beta_compare_optimized(beta_a1,beta_b1,beta_a2,beta_b2)
% Calculate CDF(Delta), Pr(delta <= 0) 

if nargin == 2
    model = 1;
elseif nargin == 4
    model = 2;
end


K = size(beta_a1,1);
H = size(beta_a1,2);

prob_diff = zeros(K,K,H);
ks_dist = zeros(K,K,H);
for h = 1:H
    for j = 1:K
        if model == 1 
            kend = j;
        else
            kend = K;
        end
        for k = 1:kend
            if model == 1
                a1 = beta_a1(j,h);
                b1 = beta_b1(j,h);
                a2 = beta_a1(k,h);
                b2 = beta_b1(k,h);
            else
                a1 = beta_a1(j,h);
                b1 = beta_b1(j,h);
                a2 = beta_a2(k,h);
                b2 = beta_b2(k,h);
            end
            % Pr(Delta<=0) computed directly (no Delta-grid CDF)
            prob_diff(j,k,h) = beta_compare_cdf0_optimized(a1,b1,a2,b2);
            if nargout > 2   % Z, FZ (grid pdf/CDF) only computed when requested, for plotting
                [fZ,Z] = beta_compare_pdf_optimized(a1,b1,a2,b2,[]);
                FZ = cumsum(((fZ(2:end)+fZ(1:end-1))/2)*(Z(2)-Z(1)));
            end
            ks_dist(j,k,h) = beta_compare_ks(a1,b1,a2,b2);
            if model == 1 && k < j
                % model 1 only loops over k <= j; fill the upper triangle from
                % the exact identities Pr(X_k<=X_j) = 1 - Pr(X_j<=X_k) and
                % K-S distance symmetry (no value is invented).
                prob_diff(k,j,h) = 1 - prob_diff(j,k,h);
                ks_dist(k,j,h)   = ks_dist(j,k,h);
            end

        end
    end
end