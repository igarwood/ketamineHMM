function [ax] = plotEachState(spectrogram, path, spec_freq,color_scale,y_lim)

if nargin<3
    color_scale = [-20,15];
end

if nargin<5
    y_lim = [0,50];
end

if isscalar(color_scale)
    if color_scale==0
        color_scale = [-20,15];
    else
        color_scale = [12,45];
    end
end



K = max(path);
for k = 1:K
    rows = ceil(K/2);
    cols = 2;
    ax = subplot(rows,cols,k);
    imagesc(1:length(path==k), spec_freq, pow2db(spectrogram(path==k,:,1)'));
    box off
    set(gca,'clim',[-20 50])
    set(gca,'xticklabel',[])
    axis xy; 
    ylabel('Frequency (Hz)');
    title(strcat('State',num2str(k)));
    ylim(y_lim);
    clim(color_scale);
    colormap(gca,'jet')
    ax = gca;
end