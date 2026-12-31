import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import ffmpegStatic from 'ffmpeg-static';
import ffprobeStatic from 'ffprobe-static';
import config from '@/config';

const run = promisify(execFile);

const ffmpegBin = config.ffmpeg_path || ffmpegStatic || 'ffmpeg';
const ffprobeBin = config.ffprobe_path || ffprobeStatic.path || 'ffprobe';

// 720p on the short side keeps the aspect, -2 holds even dimensions, and never enlarges.
const SCALE =
  "scale=w='if(gt(a,1),-2,min(720,iw))':h='if(gt(a,1),min(720,ih),-2)'";
// A cover is capped the same way, so a portrait reel gets a portrait poster.

export type VideoInfo = {
  durationMs: number;
  width: number;
  height: number;
  hasAudio: boolean;
};

/** Reads the real shape of a file. Throws if it has no video stream. */
export const probeVideo = async (file: string): Promise<VideoInfo> => {
  const { stdout } = await run(
    ffprobeBin,
    [
      '-v',
      'error',
      '-print_format',
      'json',
      '-show_format',
      '-show_streams',
      file,
    ],
    { maxBuffer: 10 * 1024 * 1024 },
  );
  const probe = JSON.parse(stdout) as {
    format?: { duration?: string };
    streams?: {
      codec_type?: string;
      width?: number;
      height?: number;
    }[];
  };
  const streams = probe.streams ?? [];
  const video = streams.find(s => s.codec_type === 'video');
  if (!video) throw new Error('no video stream');
  const seconds = Number(probe.format?.duration ?? 0);
  return {
    durationMs: Math.round(seconds * 1000),
    width: video.width ?? 0,
    height: video.height ?? 0,
    hasAudio: streams.some(s => s.codec_type === 'audio'),
  };
};

/**
 * Transcodes to a 720p H.264 MP4 with faststart and AAC audio when present.
 * `-map_metadata -1` drops every tag, so EXIF, GPS and timestamps are gone.
 */
export const transcodeVideo = async (
  input: string,
  output: string,
  hasAudio: boolean,
) => {
  const args = [
    '-y',
    '-i',
    input,
    '-map',
    '0:v:0',
    ...(hasAudio ? ['-map', '0:a:0'] : ['-an']),
    '-vf',
    SCALE,
    '-c:v',
    'libx264',
    '-preset',
    'veryfast',
    '-crf',
    '23',
    '-profile:v',
    'high',
    '-pix_fmt',
    'yuv420p',
    ...(hasAudio ? ['-c:a', 'aac', '-b:a', '128k'] : []),
    '-map_metadata',
    '-1',
    '-movflags',
    '+faststart',
    output,
  ];
  await run(ffmpegBin, args, { maxBuffer: 10 * 1024 * 1024 });
};

/** One frame at `atMs` as a WebP poster, scaled and stripped of metadata. */
export const extractCover = async (
  input: string,
  output: string,
  atMs: number,
) => {
  const args = [
    '-y',
    '-ss',
    (Math.max(0, atMs) / 1000).toFixed(3),
    '-i',
    input,
    '-frames:v',
    '1',
    '-vf',
    SCALE,
    '-map_metadata',
    '-1',
    '-q:v',
    '80',
    output,
  ];
  await run(ffmpegBin, args, { maxBuffer: 10 * 1024 * 1024 });
};
