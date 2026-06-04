function ImageEncryptionGUI
% ImageEncryptionGUI
% 图像加密与解密GUI
% 加密方法：Arnold置乱 + Logistic混沌序列异或
% 说明：
% 1. 支持灰度图和彩色图
% 2. 支持读入原始图像进行加密，也支持单独读入待解密图像进行解密
% 3. 为适配Arnold置乱，程序会将图像裁剪为方形区域
% 4. 建议使用PNG/BMP等无损格式保存加密图像

    clc;
    close all;

    % 创建界面
    fig = figure('Name', '图像加密系统', ...
        'NumberTitle', 'off', ...
        'MenuBar', 'none', ...
        'ToolBar', 'none', ...
        'Position', [100, 100, 1150, 620], ...
        'Resize', 'off', ...
        'Color', [0.94 0.94 0.94]);

    % 数据存储
    data.original = [];
    data.cropped = [];
    data.encrypted = [];
    data.externalEncrypted = [];
    data.decrypted = [];
    data.filename = '';
    data.encryptedFilename = '';
    guidata(fig, data);

    % 原图显示区
    uicontrol(fig, 'Style', 'text', ...
        'String', '原始图像', ...
        'FontSize', 12, ...
        'FontWeight', 'bold', ...
        'BackgroundColor', [0.94 0.94 0.94], ...
        'Position', [170 575 120 25]);

    ax1 = axes('Parent', fig, 'Units', 'pixels', ...
        'Position', [40 250 320 300]);
    axis(ax1, 'off');

    % 加密图显示区
    uicontrol(fig, 'Style', 'text', ...
        'String', '加密图像', ...
        'FontSize', 12, ...
        'FontWeight', 'bold', ...
        'BackgroundColor', [0.94 0.94 0.94], ...
        'Position', [510 575 120 25]);

    ax2 = axes('Parent', fig, 'Units', 'pixels', ...
        'Position', [415 250 320 300]);
    axis(ax2, 'off');

    % 解密图显示区
    uicontrol(fig, 'Style', 'text', ...
        'String', '解密图像', ...
        'FontSize', 12, ...
        'FontWeight', 'bold', ...
        'BackgroundColor', [0.94 0.94 0.94], ...
        'Position', [850 575 120 25]);

    ax3 = axes('Parent', fig, 'Units', 'pixels', ...
        'Position', [790 250 320 300]);
    axis(ax3, 'off');

    % 参数设置面板
    panel = uipanel(fig, 'Title', '加密参数设置', ...
        'FontSize', 11, ...
        'Position', [0.05 0.03 0.55 0.28]);

    uicontrol(panel, 'Style', 'text', ...
        'String', 'Logistic初值 x0 (0~1):', ...
        'HorizontalAlignment', 'left', ...
        'FontSize', 10, ...
        'Position', [20 110 150 25]);

    edit_x0 = uicontrol(panel, 'Style', 'edit', ...
        'String', '0.5123', ...
        'FontSize', 10, ...
        'Position', [180 112 120 25]);

    uicontrol(panel, 'Style', 'text', ...
        'String', 'Logistic参数 r (建议3.99):', ...
        'HorizontalAlignment', 'left', ...
        'FontSize', 10, ...
        'Position', [20 70 150 25]);

    edit_r = uicontrol(panel, 'Style', 'edit', ...
        'String', '3.99', ...
        'FontSize', 10, ...
        'Position', [180 72 120 25]);

    uicontrol(panel, 'Style', 'text', ...
        'String', 'Arnold置乱次数:', ...
        'HorizontalAlignment', 'left', ...
        'FontSize', 10, ...
        'Position', [20 30 150 25]);

    edit_iter = uicontrol(panel, 'Style', 'edit', ...
        'String', '10', ...
        'FontSize', 10, ...
        'Position', [180 32 120 25]);

    % 操作按钮
    uicontrol(fig, 'Style', 'pushbutton', ...
        'String', '读入原始图像', ...
        'FontSize', 11, ...
        'Position', [660 180 140 40], ...
        'Callback', @loadImageCallback);

    uicontrol(fig, 'Style', 'pushbutton', ...
        'String', '加密图像', ...
        'FontSize', 11, ...
        'Position', [830 180 140 40], ...
        'Callback', @encryptCallback);

    uicontrol(fig, 'Style', 'pushbutton', ...
        'String', '读入待解密图像', ...
        'FontSize', 11, ...
        'Position', [660 125 140 40], ...
        'Callback', @loadEncryptedImageCallback);

    uicontrol(fig, 'Style', 'pushbutton', ...
        'String', '解密图像', ...
        'FontSize', 11, ...
        'Position', [830 125 140 40], ...
        'Callback', @decryptCallback);

    uicontrol(fig, 'Style', 'pushbutton', ...
        'String', '保存加密图像', ...
        'FontSize', 11, ...
        'Position', [660 70 140 40], ...
        'Callback', @saveEncryptedCallback);

    uicontrol(fig, 'Style', 'pushbutton', ...
        'String', '保存解密图像', ...
        'FontSize', 11, ...
        'Position', [830 70 140 40], ...
        'Callback', @saveDecryptedCallback);

    uicontrol(fig, 'Style', 'pushbutton', ...
        'String', '退出系统', ...
        'FontSize', 11, ...
        'Position', [745 15 140 40], ...
        'Callback', @(~,~) close(fig));

    % 状态栏
    statusText = uicontrol(fig, 'Style', 'text', ...
        'String', '状态：等待操作', ...
        'HorizontalAlignment', 'left', ...
        'FontSize', 10, ...
        'BackgroundColor', [0.94 0.94 0.94], ...
        'ForegroundColor', [0 0.3 0.7], ...
        'Position', [40 210 1060 25]);

    % ================= 回调函数 =================
    function loadImageCallback(~, ~)
        [file, path] = uigetfile({'*.jpg;*.jpeg;*.png;*.bmp;*.tif', ...
            '图像文件 (*.jpg, *.jpeg, *.png, *.bmp, *.tif)'}, '选择原始图像');
        if isequal(file, 0)
            set(statusText, 'String', '状态：取消读入原始图像');
            return;
        end

        img = imread(fullfile(path, file));
        data = guidata(fig);
        data.original = img;
        data.filename = file;

        % 裁剪为方形，适配Arnold置乱
        [h, w, ~] = size(img);
        n = min(h, w);
        data.cropped = img(1:n, 1:n, :);
        data.encrypted = [];
        data.externalEncrypted = [];
        data.decrypted = [];
        guidata(fig, data);

        axes(ax1);
        imshow(data.cropped, []);
        title('原始图像（方形裁剪后）');

        cla(ax2);
        cla(ax3);
        axis(ax2, 'off');
        axis(ax3, 'off');

        set(statusText, 'String', sprintf('状态：已读入原始图像 %s，尺寸裁剪为 %d×%d', file, n, n));
    end

    function loadEncryptedImageCallback(~, ~)
        [file, path] = uigetfile({'*.jpg;*.jpeg;*.png;*.bmp;*.tif', ...
            '图像文件 (*.jpg, *.jpeg, *.png, *.bmp, *.tif)'}, '选择待解密图像');
        if isequal(file, 0)
            set(statusText, 'String', '状态：取消读入待解密图像');
            return;
        end

        img = imread(fullfile(path, file));
        data = guidata(fig);

        % 裁剪为方形，适配Arnold逆置乱
        [h, w, ~] = size(img);
        n = min(h, w);
        data.externalEncrypted = img(1:n, 1:n, :);
        data.decrypted = [];
        data.encryptedFilename = file;
        guidata(fig, data);

        axes(ax2);
        imshow(data.externalEncrypted, []);
        title('待解密图像（外部读入）');

        cla(ax3);
        axis(ax3, 'off');

        set(statusText, 'String', sprintf('状态：已读入待解密图像 %s，尺寸裁剪为 %d×%d', file, n, n));
    end

    function encryptCallback(~, ~)
        data = guidata(fig);
        if isempty(data.cropped)
            errordlg('请先读入原始图像！', '提示');
            return;
        end

        [x0, r, iter, ok] = getParams();
        if ~ok
            return;
        end

        img = data.cropped;
        enc = encryptImage(img, x0, r, iter);
        data.encrypted = enc;
        guidata(fig, data);

        axes(ax2);
        imshow(enc, []);
        title('加密图像');

        set(statusText, 'String', '状态：图像加密完成');
    end

    function decryptCallback(~, ~)
        data = guidata(fig);

        [x0, r, iter, ok] = getParams();
        if ~ok
            return;
        end

        % 优先解密外部读入的待解密图像；若没有，则解密当前加密结果
        if ~isempty(data.externalEncrypted)
            encInput = data.externalEncrypted;
            sourceName = '外部读入待解密图像';
        elseif ~isempty(data.encrypted)
            encInput = data.encrypted;
            sourceName = '当前加密结果';
        else
            errordlg('请先读入待解密图像，或先执行加密操作！', '提示');
            return;
        end

        dec = decryptImage(encInput, x0, r, iter);
        data.decrypted = dec;
        guidata(fig, data);

        axes(ax3);
        imshow(dec, []);
        title('解密图像');

        set(statusText, 'String', ['状态：图像解密完成（来源：', sourceName, '）']);
    end

    function saveEncryptedCallback(~, ~)
        data = guidata(fig);
        if isempty(data.encrypted)
            errordlg('当前没有可保存的加密图像！', '提示');
            return;
        end

        [file, path] = uiputfile({'*.png', 'PNG 图像 (*.png)'; ...
                                  '*.bmp', 'BMP 图像 (*.bmp)'}, ...
                                  '保存加密图像', 'encrypted_image.png');
        if isequal(file, 0)
            set(statusText, 'String', '状态：取消保存加密图像');
            return;
        end

        imwrite(data.encrypted, fullfile(path, file));
        set(statusText, 'String', ['状态：加密图像已保存到 ', fullfile(path, file)]);
    end

    function saveDecryptedCallback(~, ~)
        data = guidata(fig);
        if isempty(data.decrypted)
            errordlg('当前没有可保存的解密图像！', '提示');
            return;
        end

        [file, path] = uiputfile({'*.png', 'PNG 图像 (*.png)'; ...
                                  '*.bmp', 'BMP 图像 (*.bmp)'}, ...
                                  '保存解密图像', 'decrypted_image.png');
        if isequal(file, 0)
            set(statusText, 'String', '状态：取消保存解密图像');
            return;
        end

        imwrite(data.decrypted, fullfile(path, file));
        set(statusText, 'String', ['状态：解密图像已保存到 ', fullfile(path, file)]);
    end

    function [x0, r, iter, ok] = getParams()
        x0 = str2double(get(edit_x0, 'String'));
        r = str2double(get(edit_r, 'String'));
        iter = round(str2double(get(edit_iter, 'String')));
        ok = true;

        if isnan(x0) || x0 <= 0 || x0 >= 1
            errordlg('x0 必须在 (0,1) 范围内！', '参数错误');
            ok = false;
            return;
        end
        if isnan(r) || r <= 0 || r > 4
            errordlg('r 应在 (0,4] 范围内！', '参数错误');
            ok = false;
            return;
        end
        if isnan(iter) || iter < 1
            errordlg('置乱次数必须为正整数！', '参数错误');
            ok = false;
            return;
        end
    end
end

% ================= 加密函数 =================
function enc = encryptImage(img, x0, r, iter)
    img_uint8 = im2uint8(img);
    scrambled = arnoldScrambleColor(img_uint8, iter);
    key = generateLogisticKey(size(scrambled), x0, r);
    enc = bitxor(scrambled, key);
end

% ================= 解密函数 =================
function dec = decryptImage(enc, x0, r, iter)
    enc_uint8 = im2uint8(enc);
    key = generateLogisticKey(size(enc_uint8), x0, r);
    descrambled_input = bitxor(enc_uint8, key);
    dec = inverseArnoldScrambleColor(descrambled_input, iter);
end

% ================= Logistic密钥生成 =================
function key = generateLogisticKey(sz, x0, r)
    totalNum = prod(sz);
    seq = zeros(totalNum, 1);
    x = x0;

    % 跳过前若干次迭代，减少初值瞬态影响
    for i = 1:100
        x = r * x * (1 - x);
    end

    for i = 1:totalNum
        x = r * x * (1 - x);
        seq(i) = x;
    end

    seq = uint8(mod(floor(seq * 1e14), 256));
    key = reshape(seq, sz);
end

% ================= Arnold置乱（彩色支持） =================
function out = arnoldScrambleColor(img, iter)
    [n, m, ~] = size(img);
    if n ~= m
        error('Arnold置乱要求输入为方阵图像。');
    end

    out = img;
    for k = 1:iter
        tmp = zeros(size(out), 'uint8');
        for x = 0:n-1
            for y = 0:n-1
                newX = mod(x + y, n);
                newY = mod(x + 2*y, n);
                tmp(newX+1, newY+1, :) = out(x+1, y+1, :);
            end
        end
        out = tmp;
    end
end

% ================= Arnold逆置乱（彩色支持） =================
function out = inverseArnoldScrambleColor(img, iter)
    [n, m, ~] = size(img);
    if n ~= m
        error('Arnold逆置乱要求输入为方阵图像。');
    end

    out = img;
    for k = 1:iter
        tmp = zeros(size(out), 'uint8');
        for x = 0:n-1
            for y = 0:n-1
                oldX = mod(2*x - y, n);
                oldY = mod(-x + y, n);
                tmp(oldX+1, oldY+1, :) = out(x+1, y+1, :);
            end
        end
        out = tmp;
    end
end
