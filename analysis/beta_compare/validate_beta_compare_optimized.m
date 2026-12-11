% validate_beta_compare_optimized.m
% Detailed comparison of beta_compare / beta_compare_pdf (original) against
% beta_compare_optimized / beta_compare_pdf_optimized, with validation
% against exact / independent references.
%
% Checks
%   1. pdf of Delta = X1-X2: original vs optimized (overlay + difference)
%   2. pdf sanity of the optimized version: mass, mean, variance vs analytic
%   3. prob_diff = Pr(Delta<=0): original vs optimized vs reference
%        reference = exact polynomial integral (integer Beta parameters),
%                    0.5 for identical Betas, Monte Carlo otherwise
%   4. symmetry: p(1,2)+p(2,1) = 1 and identical Betas -> 0.5
%   5. warnings raised and run time
%
% Figures are saved to validation_figs/ (override by defining `outDir`
% before running). ks_dist is not compared: both versions call the same
% (random) beta_compare_ks.

here = fileparts(mfilename('fullpath'));
if ~exist('outDir','var'), outDir = fullfile(here,'validation_figs'); end
if ~exist(outDir,'dir'), mkdir(outDir); end
addpath(here);
rng(1);
warning('on','all'); warning('off','backtrace');

% ---- parameter sets [a1 b1 a2 b2] -----------------------------------------
P = [ 2    3    4    2
      5    5    5    5
      1    1    1    1
      10   3    2    8
      3    3    2    5
      5    1    2    6
      2    3    2    3      % identical
      1.5  2    3    1.2
      0.7  1.5  2    0.9
      0.3  0.5  2    0.3
      0.5  0.5  0.5  0.5    % identical, singular
      0.05 0.5  0.2  3 ];
% Quick mode (default): small subset, ~15 s. Set quick=false before running
% for all parameter sets (the original beta_compare costs ~1.5 s per call).
if ~exist('quick','var'), quick = true; end
% (set 12 = [0.05 0.5 0.2 3] is excluded from quick mode: the ORIGINAL
%  beta_compare hits the integral interval limit at nearly every Delta and
%  can take minutes on it.)
if quick, P = P([1 3 7 9 10 11],:); end
nP = size(P,1);
lbl = arrayfun(@(i) sprintf('%d: [%s]',i,strtrim(sprintf('%g ',P(i,:)))),1:nP,'uni',0);
isIdentical = P(:,1)==P(:,3) & P(:,2)==P(:,4);
isInt = all(P==round(P),2);
NMC = 2e6;                                   % Monte Carlo samples (s.e. ~3e-4)

% ---- 1/2. pdf comparison ---------------------------------------------------
Dgrid = linspace(-0.999,0.999,400);
fOld = zeros(nP,numel(Dgrid)); fNew = fOld;
wPdfOld = false(nP,1); wPdfNew = false(nP,1);
tPdfOld = zeros(nP,1); tPdfNew = zeros(nP,1);
for i = 1:nP
    p = num2cell(P(i,:));
    [fOld(i,:),wPdfOld(i),tPdfOld(i)] = timed(@() beta_compare_pdf(p{:},Dgrid));
    [fNew(i,:),wPdfNew(i),tPdfNew(i)] = timed(@() beta_compare_pdf_optimized(p{:},Dgrid));
end
pdfDiff = abs(fNew-fOld);
pdfDiff(~isfinite(fOld)) = NaN;           % original non-finite: not comparable

% analytic moments of Delta on a grid clustered at +-1 (D = tanh(u))
u = linspace(-9,9,1500); Dt = tanh(u); wt = 1-Dt.^2;
mass = zeros(nP,1); mErr = mass; vErr = mass;
for i = 1:nP
    a1=P(i,1); b1=P(i,2); a2=P(i,3); b2=P(i,4);
    f = beta_compare_pdf_optimized(a1,b1,a2,b2,Dt);
    mu = a1/(a1+b1) - a2/(a2+b2);
    va = a1*b1/((a1+b1)^2*(a1+b1+1)) + a2*b2/((a2+b2)^2*(a2+b2+1));
    mass(i) = trapz(u,f.*wt);
    mErr(i) = trapz(u,Dt.*f.*wt) - mu;
    vErr(i) = trapz(u,(Dt-mu).^2.*f.*wt) - va;
end

% ---- 3/4/5. prob_diff: original vs optimized vs reference -------------------
pOld = zeros(nP,1); pNew = pOld; pOldSw = pOld; pNewSw = pOld;
wOld = false(nP,1); wNew = wOld; tOld = pOld; tNew = pOld;
ref = pOld; refSE = pOld; refKind = strings(nP,1);
for i = 1:nP
    q = P(i,:); qs = q([3 4 1 2]);
    [pOld(i),wOld(i),tOld(i)] = timed(@() beta_compare(q(1),q(2),q(3),q(4)));
    [pNew(i),wNew(i),tNew(i)] = timed(@() beta_compare_optimized(q(1),q(2),q(3),q(4)));
    if quick, pOldSw(i) = NaN;
    else,     pOldSw(i) = timed(@() beta_compare(qs(1),qs(2),qs(3),qs(4)));
    end
    pNewSw(i) = timed(@() beta_compare_optimized(qs(1),qs(2),qs(3),qs(4)));
    if isIdentical(i)
        ref(i) = 0.5; refKind(i) = "exact (identical)";
    elseif isInt(i)
        ref(i) = exactIntegerProb(q); refKind(i) = "exact (polynomial)";
    else
        ref(i) = mean(betarnd(q(1),q(2),NMC,1) <= betarnd(q(3),q(4),NMC,1));
        refSE(i) = sqrt(ref(i)*(1-ref(i))/NMC); refKind(i) = "Monte Carlo";
    end
    fprintf('%-28s old %.8f  new %.8f  ref %.8f (%s)\n',lbl{i},pOld(i),pNew(i),ref(i),refKind(i));
end
errOld = abs(pOld-ref); errNew = abs(pNew-ref);
symOld = abs(pOld+pOldSw-1); symNew = abs(pNew+pNewSw-1);

% ---- summary table ------------------------------------------------------------
T = table(lbl',pOld,pNew,ref,errOld,errNew,symOld,symNew,wPdfOld,wPdfNew,wOld,wNew,tOld,tNew, ...
    'VariableNames',{'params','p_old','p_new','p_ref','err_old','err_new', ...
    'swapErr_old','swapErr_new','pdfWarn_old','pdfWarn_new','warn_old','warn_new','sec_old','sec_new'});
disp(T);
writetable(T,fullfile(outDir,'validation_summary.csv'));

% ---- figures ---------------------------------------------------------------
co = lines(2); floorE = 1e-16;
x = 1:nP;

f1 = figure('Position',[50 50 1400 800],'Color','w');
tl = tiledlayout(3,4,'TileSpacing','compact','Padding','compact');
for i = 1:nP
    nexttile; hold on;
    plot(Dgrid,fOld(i,:),'-','Color',co(1,:),'LineWidth',2);
    plot(Dgrid,fNew(i,:),'--','Color',co(2,:),'LineWidth',1.5);
    title(lbl{i},'FontSize',9); box on; grid on;
    if min(fNew(i,:))>0 && max(fNew(i,:))/min(fNew(i,:))>1e3, set(gca,'YScale','log'); end
end
lg = legend({'original','optimized'},'Orientation','horizontal'); lg.Layout.Tile = 'north';
xlabel(tl,'\Delta = X_1 - X_2'); ylabel(tl,'f(\Delta)');
title(tl,'1. pdf of \Delta: original vs optimized');
exportgraphics(f1,fullfile(outDir,'fig1_pdf_overlay.png'),'Resolution',150);

f2 = figure('Position',[50 50 1000 550],'Color','w'); hold on;
cmap = parula(nP);
for i = 1:nP
    d = pdfDiff(i,:); d(d==0) = floorE;
    plot(Dgrid,d,'Color',cmap(i,:),'LineWidth',1.3);
end
set(gca,'YScale','log'); grid on; box on;
xlabel('\Delta'); ylabel('|f_{opt} - f_{orig}|');
title('1b. pdf difference (original non-finite points excluded)');
legend(lbl,'Location','eastoutside','FontSize',8);
exportgraphics(f2,fullfile(outDir,'fig2_pdf_difference.png'),'Resolution',150);

f3 = figure('Position',[50 50 1200 450],'Color','w');
tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
nexttile; bar(x,mass); yline(1,'r--'); ylim([0 1.05]); title('mass of optimized pdf over (-1,1)');
xlabel('parameter set'); grid on;
nexttile; bar(x,max(abs(mErr),floorE)); set(gca,'YScale','log'); title('|mean - analytic|');
xlabel('parameter set'); grid on;
nexttile; bar(x,max(abs(vErr),floorE)); set(gca,'YScale','log'); title('|variance - analytic|');
xlabel('parameter set'); grid on;
sgtitle('2. optimized pdf vs analytic moments (mass < 1 for small parameters = tail beyond grid, |\Delta|>0.99999998)');
exportgraphics(f3,fullfile(outDir,'fig3_pdf_moments.png'),'Resolution',150);

f4 = figure('Position',[50 50 1200 800],'Color','w');
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
nexttile; hold on;
plot([0 1],[0 1],'k:'); plot(ref,pOld,'o','Color',co(1,:),'MarkerSize',8,'LineWidth',1.5);
plot(ref,pNew,'x','Color',co(2,:),'MarkerSize',9,'LineWidth',1.5);
axis square; grid on; xlabel('reference Pr(\Delta \leq 0)'); ylabel('computed'); legend({'y=x','original','optimized'},'Location','northwest');
title('3. prob\_diff vs reference');
nexttile; hold on;
b = bar(x,[max(errOld,floorE) max(errNew,floorE)]); b(1).FaceColor = co(1,:); b(2).FaceColor = co(2,:);
plot(x(refSE>0),refSE(refSE>0),'k_','MarkerSize',14,'LineWidth',2);
set(gca,'YScale','log'); grid on; xlabel('parameter set'); ylabel('|computed - reference|');
legend({'original','optimized','Monte Carlo s.e. (limit for MC refs)'},'Location','northwest');
title('3b. error vs reference');
nexttile; hold on;
b = bar(x,[symOld+(symOld<floorE).*(floorE-symOld) max(symNew,floorE)]); b(1).FaceColor = co(1,:); b(2).FaceColor = co(2,:);
set(gca,'YScale','log'); grid on; xlabel('parameter set'); ylabel('|p_{12}+p_{21}-1|');
legend({'original','optimized'},'Location','northwest'); title('4. swap symmetry (should be 0)');
nexttile; hold on;
b = bar(x(isIdentical),[max(errOld(isIdentical),floorE) max(errNew(isIdentical),floorE)]);
b(1).FaceColor = co(1,:); b(2).FaceColor = co(2,:);
set(gca,'YScale','log','XTick',x(isIdentical)); grid on; xlabel('parameter set (identical Betas)'); ylabel('|p - 0.5|');
title('4b. identical Betas -> exactly 0.5');
exportgraphics(f4,fullfile(outDir,'fig4_probdiff_validation.png'),'Resolution',150);

f5 = figure('Position',[50 50 1100 450],'Color','w');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
nexttile; b = bar(x,[double(wOld|wPdfOld) double(wNew|wPdfNew)]);
b(1).FaceColor = co(1,:); b(2).FaceColor = co(2,:); ylim([0 1.2]); yticks([0 1]); yticklabels({'none','warned'});
xlabel('parameter set'); title('5. MATLAB warning raised'); legend({'original','optimized'}); grid on;
nexttile; b = bar(x,[tOld tNew]); b(1).FaceColor = co(1,:); b(2).FaceColor = co(2,:);
set(gca,'YScale','log'); xlabel('parameter set'); ylabel('seconds per beta\_compare call (incl. K-S)'); grid on;
legend({'original','optimized'}); title('5b. run time');
exportgraphics(f5,fullfile(outDir,'fig5_warnings_time.png'),'Resolution',150);

% ---- Fig 6: the two Beta distributions for the worst original-version case ----
[~,iw] = max(errOld);                      % parameter set where the original is worst
q = P(iw,:);
f6 = figure('Position',[50 50 1100 450],'Color','w');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
xx = linspace(1e-6,1-1e-6,5000);
f1d = betapdf(xx,q(1),q(2)); f2d = betapdf(xx,q(3),q(4));
nexttile; hold on;
plot(xx,f1d,'-','Color',co(1,:),'LineWidth',2);
plot(xx,f2d,'-','Color',co(2,:),'LineWidth',2);
set(gca,'YScale','log'); grid on; box on; xlabel('x'); ylabel('density (log scale)');
legend({sprintf('X_1 ~ Beta(%g,%g)',q(1),q(2)),sprintf('X_2 ~ Beta(%g,%g)',q(3),q(4))});
title('linear x');
nexttile; hold on;
plot(xx,f1d,'-','Color',co(1,:),'LineWidth',2);
plot(xx,f2d,'-','Color',co(2,:),'LineWidth',2);
set(gca,'XScale','log','YScale','log'); grid on; box on; xlabel('x (log scale)');
title('log x: behaviour at the x \rightarrow 0 asymptote');
sgtitle(sprintf('6. Beta distributions for set %d (largest original error: %.3g)',iw,errOld(iw)));
exportgraphics(f6,fullfile(outDir,'fig6_worst_case_betas.png'),'Resolution',150);

fprintf('\nFigures and validation_summary.csv saved to %s\n',outDir);

% =============================== local functions ===============================
function [out,warned,t] = timed(fn)
    % Run fn with MATLAB warning text suppressed (swallowed by evalc), but
    % still record whether any warning was raised.
    lastwarn(''); tic;
    txt = evalc('out = fn();');
    t = toc;
    warned = ~isempty(lastwarn) || contains(txt,'Warning');
end

function p = exactIntegerProb(q)
    % Pr(X1<=X2) for integer Beta parameters via exact polynomial integration
    p1 = betaPoly(q(1),q(2)); p2 = betaPoly(q(3),q(4));
    I = polyint(conv(polyint(p1),p2));
    p = polyval(I,1) - polyval(I,0);
end

function c = betaPoly(a,b)
    c = 1; for k = 1:b-1, c = conv(c,[-1 1]); end
    c = conv([1 zeros(1,a-1)],c)/beta(a,b);
end
