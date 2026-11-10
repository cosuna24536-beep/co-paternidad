import { Audio, Sequence, staticFile } from "remotion";

export const Sfx: React.FC<{ at: number; name: string; volume?: number }> = ({
  at,
  name,
  volume = 0.5,
}) => (
  <Sequence from={at} layout="none">
    <Audio src={`https://remotion.media/${name}.wav`} volume={volume} />
  </Sequence>
);

export const Vo: React.FC<{ at: number; name: string }> = ({ at, name }) => (
  <Sequence from={at} layout="none">
    <Audio src={staticFile(`vo/${name}.wav`)} />
  </Sequence>
);
