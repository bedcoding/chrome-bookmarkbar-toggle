// 쓰고 있는 운영체제의 설치 방법만 보여 준다.
chrome.runtime.getPlatformInfo().then(({ os }) => {
  const shown = os === 'win' || os === 'mac' ? os : 'other';
  for (const el of document.querySelectorAll(`[data-os="${shown}"]`)) el.hidden = false;
});
