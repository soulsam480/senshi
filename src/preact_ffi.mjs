import { useEffect } from "preact/compat";

function use_unmount(callback) {
	useEffect(() => {
		return callback;
	}, []);
}

export { use_unmount };
