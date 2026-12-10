function [ax] = plotSpectrogram(spectrogram, time, spec_freq, cl, tunit, yl)

if nargin<4
    cl = [-20,15]; 
elseif isscalar(cl)
    if cl == 0
        cl = [-20,15]; 
    elseif cl == 1
        cl = [12, 45];
    end
end

if nargin<5 tunit = 'minutes'; end
if nargin<6 yl = [0 55]; end

imagesc(time, spec_freq, pow2db(spectrogram(:,:,1)'));
ax = gca;
set(gca, 'Ticklength', [0 0])

box off
axis xy; 
ylabel('Frequency (Hz)');
c = colorbar;
ylabel(c,'Power (dB)');
ylim(yl)
set(gcf,'renderer','Painters')


clim(cl);
colormap(gca,'jet')
xlim([min(time),max(time)]);
if strcmp(tunit, 'minutes')
    xlabel('Time (min)')
else
    xlabel('Time (s)')
end

end